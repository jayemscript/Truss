# Publish crates in dependency order and verify each registry result.
function Get-ReleaseRegistryPackageState {
    param([Parameter(Mandatory)][psobject] $Package, [Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $ExpectedChecksum)
    $published = Get-RegistryVersion -PackageName $Package.name -Version $Release.Version
    if (-not $published) { return $false }
    if ($published.checksum -ne $ExpectedChecksum) { throw "Registry package $($Package.name) $($Release.Version) has a checksum that differs from the reviewed archive." }
    return $true
}

function Wait-ForRegistryPackage {
    param([Parameter(Mandatory)][psobject] $Package, [Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $ExpectedChecksum)
    $deadline = [DateTime]::UtcNow.AddMinutes(8)
    while ([DateTime]::UtcNow -lt $deadline) {
        try {
            if (Get-ReleaseRegistryPackageState -Package $Package -Release $Release -ExpectedChecksum $ExpectedChecksum) { return }
        }
        catch {
            if ($_.Exception.Message -match 'checksum that differs') { throw }
        }
        Start-Sleep -Seconds 10
    }
    if (Get-ReleaseRegistryPackageState -Package $Package -Release $Release -ExpectedChecksum $ExpectedChecksum) { return }
    throw "Timed out waiting for $($Package.name) $($Release.Version) to appear in crates.io. The upload may have succeeded. Resume to recheck registry state before retrying."
}

function Assert-InitialCrateNamesAreAvailable {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $Token)
    foreach ($package in $Release.Packages) {
        if (Test-CrateNameAvailable -PackageName $package.name) {
            Write-ReleaseStatus -Message "$($package.name) is available on crates.io"
        }
        else {
            Assert-CrateNameOwnership -PackageName $package.name -Token $Token
        }
    }
}

function Invoke-PublishedCliVerification {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][psobject] $State)
    if ($State.CliVerified) { return }
    $installRoot = Join-Path (Get-ReleaseStateDirectory) "cli-$($Release.Version)"
    $tempRoot = Join-Path ([IO.Path]::GetTempPath()) ("truss-release-" + [guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($tempRoot)
    try {
        Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('install', 'truss-rs-cli', '--version', $Release.Version, '--locked', '--root', $installRoot, '--force') -WorkingDirectory $script:RepoRoot -FailureMessage 'Could not install the published Truss CLI for verification.' | Out-Host
        $executableName = if ($IsWindows) { 'truss-rs.exe' } else { 'truss-rs' }
        $trussPath = Join-Path $installRoot "bin/$executableName"
        if (-not (Test-Path -LiteralPath $trussPath -PathType Leaf)) { throw "Installed CLI executable was not found at '$trussPath'." }
        $verificationScript = Join-Path $script:RepoRoot 'scripts/verify-generated-app.ps1'
        Invoke-RequiredProcess -FilePath 'pwsh' -ArgumentList @('-NoProfile', '-NonInteractive', '-File', $verificationScript, '-TrussPath', $trussPath, '-WorkingDirectory', $tempRoot) -WorkingDirectory $script:RepoRoot -FailureMessage 'The installed CLI generated-application verification failed.' | Out-Host
        $State.CliVerified = $true
        Update-ReleaseProgress -State $State
    }
    finally {
        if (Test-Path -LiteralPath $tempRoot -PathType Container) {
            $resolvedTemp = (Resolve-Path -LiteralPath $tempRoot).Path
            $tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
            if (-not $resolvedTemp.StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase)) { throw 'Refusing to remove generated-app verification data outside the temporary directory.' }
            Remove-Item -LiteralPath $resolvedTemp -Recurse -Force
        }
    }
}

function Invoke-ReleaseSequence {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][psobject] $State, [Parameter(Mandatory)][string] $Token)
    for ($index = 0; $index -lt $Release.Packages.Count; $index++) {
        $package = $Release.Packages[$index]
        $checksumProperty = $State.PackageChecksums.PSObject.Properties[$package.name]
        $currentChecksum = Get-LivePackageChecksum -PackageName $package.name -Version $Release.Version
        if ($checksumProperty) {
            if ($currentChecksum -ne $checksumProperty.Value) {
                throw "Local archive for $($package.name) differs from the checksum saved for this release. Refusing to continue."
            }
            $checksum = $checksumProperty.Value
        }
        else {
            $checksum = $currentChecksum
            $State.PackageChecksums | Add-Member -MemberType NoteProperty -Name $package.name -Value $checksum -Force
            Update-ReleaseProgress -State $State
        }
        $position = $index + 1
        if (Get-ReleaseRegistryPackageState -Package $package -Release $Release -ExpectedChecksum $checksum) {
            Add-PublishedPackage -State $State -PackageName $package.name
            Write-Host "[$position/$($Release.Packages.Count)] $($package.name) $($Release.Version) already verified on crates.io"
            continue
        }
        Write-Host "[$position/$($Release.Packages.Count)] Publishing $($package.name) $($Release.Version)"
        $cargoReportedFailure = $false
        try { Invoke-CargoPublish -PackageName $package.name -Token $Token | Out-Host }
        catch {
            $cargoReportedFailure = $true
            $cargoError = $_.Exception.Message
            if ($cargoError -match '(?i)403|401|unauthori[sz]ed|forbidden|invalid token|authentication|not authorized|permission denied') {
                throw "crates.io rejected the configured API token or it lacks permission to publish $($package.name). Verify the token and package ownership."
            }
            if ($cargoError -match '(?i)could not compile|failed to compile|failed to package|failed to verify|lock file needs to be updated|does not have permission') {
                throw "Cargo could not package or verify $($package.name). The release stopped before accepting this upload."
            }
            # Cargo may time out after crates.io accepts an upload, so reconcile the registry before retrying.
        }
        try { Wait-ForRegistryPackage -Package $package -Release $Release -ExpectedChecksum $checksum }
        catch {
            if ($cargoReportedFailure) { throw "Cargo reported a publish failure and crates.io did not confirm the expected archive. Resume after checking registry state." }
            throw
        }
        if ($cargoReportedFailure) { Write-ReleaseStatus -Message "Registry confirms $($package.name) $($Release.Version) uploaded despite Cargo's reported failure." -Kind WARN }
        Add-PublishedPackage -State $State -PackageName $package.name
        Write-ReleaseStatus -Message "$($package.name) $($Release.Version) is indexed and checksum verified"
    }

    Invoke-PublishedCliVerification -Release $Release -State $State
    Ensure-ReleaseTagPushed -State $State
    Ensure-GithubRelease -State $State
    $statusProposal = Write-PostPublishStatusProposal -Release $Release -State $State
    Write-Host "`nRELEASE COMPLETED"
    Write-Host "  Version: $($Release.Version)"
    Write-Host "  Git tag: https://github.com/$script:RepositorySlug/releases/tag/$($Release.Tag)"
    Write-Host "  GitHub:  https://github.com/$script:RepositorySlug/releases/tag/$($Release.Tag)"
    Write-Host '  Install: cargo install truss-rs-cli --locked'
    Write-Host '  Command: truss-rs new my-api'
    Write-Host "  Website status draft: $statusProposal"
}

function Invoke-LivePublish {
    $token = Get-CratesIoToken
    Assert-ReleaseTools
    $release = Get-ReleaseMetadata
    $commit = Assert-LiveRepositoryState
    Assert-ReleaseTagAndGithubState -Release $release
    Assert-InitialCrateNamesAreAvailable -Release $release -Token $token
    $null = Invoke-CompleteVerification -Release $release
    Assert-RegistryPreflight -Release $release
    Archive-ObsoleteReleaseProgress -Version $release.Version
    $state = New-ReleaseProgress -Release $release -Commit $commit
    Save-ReleaseState -State $state
    Show-ReleaseSummary -Release $release -Mode 'AUTOMATIC PUBLISH'
    Invoke-ReleaseSequence -Release $release -State $state -Token $token
}

function Invoke-ResumePublish {
    $token = Get-CratesIoToken
    Assert-ReleaseTools
    $release = Get-ReleaseMetadata
    $commit = Assert-LiveRepositoryState
    $state = Read-ReleaseState -Version $release.Version
    Assert-ReleaseProgress -State $state -Release $release -Commit $commit
    $null = Invoke-CompleteVerification -Release $release
    Show-ReleaseSummary -Release $release -Mode 'AUTOMATIC RESUME'
    Invoke-ReleaseSequence -Release $release -State $state -Token $token
}

function Invoke-ReleaseDryRun {
    $release = Get-ReleaseMetadata
    Assert-RequiredTools -Names @('cargo', 'pnpm')
    $checksums = Invoke-CompleteVerification -Release $release
    Assert-RegistryPreflight -Release $release -AllowPublished
    Show-ReleaseSummary -Release $release -Mode 'DRY RUN'
    Write-ReleaseSection -Title 'Dry run result'
    Write-ReleaseStatus -Message "All checks completed. $($checksums.Count) package archives were inspected. No registry uploads, tags or GitHub Releases were created."
}

function Show-ReleaseSummary {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $Mode)
    Write-Host ''
    Write-Host 'TRUSS RELEASE MANAGER'
    Write-Host '────────────────────────────────────────────'
    Write-Host "Version       $($Release.Version)"
    Write-Host "Tag           $($Release.Tag)"
    Write-Host "Repository    $script:RepositorySlug"
    Write-Host "Mode          $Mode"
    Write-Host ''
    Write-Host 'Packages'
    for ($index = 0; $index -lt $Release.Packages.Count; $index++) {
        $package = $Release.Packages[$index]
        Write-Host ("[{0}/{1}] {2,-18} {3}" -f ($index + 1), $Release.Packages.Count, $package.name, $Release.Version)
        Write-Host "      $($package.description)"
    }
    Write-Host ''
    Write-Host 'Release title'
    Write-Host $Release.Title
}
