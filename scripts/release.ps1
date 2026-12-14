# Dispatch the noninteractive release manager actions.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('Info', 'Check', 'Package', 'DryRun', 'Publish', 'Resume', 'Version', 'Docs')][string] $Action,
    [string] $Version
)

$releaseDirectory = Join-Path $PSScriptRoot 'release'
# Publish and resume are deliberately non-interactive so automation cannot pause at a confirmation prompt.
foreach ($module in @('Common.ps1', 'Authentication.ps1', 'Validation.ps1', 'Packaging.ps1', 'Recovery.ps1', 'GitHub.ps1', 'Publishing.ps1')) {
    . (Join-Path $releaseDirectory $module)
}

function Invoke-VersionPreparation {
    param([Parameter(Mandatory)][string] $NewVersion)
    if ($NewVersion -notmatch '\A\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?\z') { throw "Version '$NewVersion' is not a valid release version. Use MAJOR.MINOR.PATCH, optionally with a prerelease suffix." }
    $release = Get-ReleaseMetadata
    if ($NewVersion -eq $release.Version) { throw "Version $NewVersion is already configured." }

    $manifestPaths = @((Join-Path $script:RepoRoot 'Cargo.toml'))
    $manifestPaths += @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot 'crates') -Filter 'Cargo.toml' -Recurse -File | ForEach-Object FullName)
    $manifestPaths += @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot 'examples') -Filter 'Cargo.toml' -Recurse -File | ForEach-Object FullName)
    $templatePaths = @(Get-ChildItem -LiteralPath (Join-Path $script:RepoRoot 'src/templates') -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Name -like '*.in' } | ForEach-Object FullName)
    $changed = [Collections.Generic.List[string]]::new()
    foreach ($path in ($manifestPaths + $templatePaths | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        $text = [IO.File]::ReadAllText($path)
        $updated = [regex]::Replace($text, '(?m)(\bversion\s*=\s*)"' + [regex]::Escape($release.Version) + '"', ('$1"' + $NewVersion + '"'))
        if ($path -eq (Join-Path $script:RepoRoot 'Cargo.toml')) {
            $workspacePattern = '(?ms)(^\[workspace\.package\]\s*.*?^version\s*=\s*)"' + [regex]::Escape($release.Version) + '"'
            if ([regex]::IsMatch($text, $workspacePattern)) { $updated = [regex]::Replace($updated, $workspacePattern, ('$1"' + $NewVersion + '"'), 1) }
            elseif ($updated -eq $text) { $updated = [regex]::Replace($text, '(?m)(^version\s*=\s*)"' + [regex]::Escape($release.Version) + '"', ('$1"' + $NewVersion + '"'), 1) }
        }
        if ($updated -ne $text) {
            [IO.File]::WriteAllText($path, $updated, [Text.UTF8Encoding]::new($false))
            $changed.Add([IO.Path]::GetRelativePath($script:RepoRoot, $path))
        }
    }

    $changelogPath = Join-Path $script:RepoRoot 'CHANGELOG.md'
    $changelog = [IO.File]::ReadAllText($changelogPath)
    $unreleasedPattern = '(?m)^##\s+\[Unreleased\]\s*$'
    if (-not [regex]::IsMatch($changelog, $unreleasedPattern)) { throw 'CHANGELOG.md must contain an [Unreleased] section before preparing a version.' }
    $placeholder = "## [$NewVersion] — TODO: release title`n`n### Added`n`n- TODO: describe the release changes.`n`n"
    $changelog = [regex]::Replace($changelog, $unreleasedPattern, ('$0' + "`n`n" + $placeholder), 1)
    [IO.File]::WriteAllText($changelogPath, $changelog, [Text.UTF8Encoding]::new($false))
    $changed.Add('CHANGELOG.md')

    Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('metadata', '--format-version', '1', '--offline') -WorkingDirectory $script:RepoRoot -FailureMessage 'Could not update the workspace lockfile offline.' | Out-Null
    Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('metadata', '--manifest-path', 'examples/modular-app/Cargo.toml', '--format-version', '1', '--offline') -WorkingDirectory $script:RepoRoot -FailureMessage 'Could not update the example lockfile offline.' | Out-Null
    Write-ReleaseSection -Title "Prepared release version $NewVersion"
    foreach ($path in $changed) { Write-Host "  $path" }
    Write-Host 'Review the manifest and changelog changes, then commit them before a live release.'
}

try {
    switch ($Action) {
        'Info' {
            $release = Get-ReleaseMetadata
            Show-ReleaseSummary -Release $release -Mode 'INFORMATION'
            Write-Host "`nCredentials file present: $(Test-Path -LiteralPath (Join-Path $script:RepoRoot 'crates-api-key.txt') -PathType Leaf)"
        }
        'Check' {
            $release = Get-ReleaseMetadata
            Assert-RequiredTools -Names @('cargo')
            Write-ReleaseStatus -Message 'Cargo workspace package metadata is valid.'
            Write-ReleaseStatus -Message "Coordinated package version is $($release.Version)."
            foreach ($package in $release.Packages) { Write-Host "  $($package.name) $($package.version) — $($package.description)" }
            $credentialPath = Join-Path $script:RepoRoot 'crates-api-key.txt'
            if (Test-Path -LiteralPath $credentialPath -PathType Leaf) {
                Assert-CratesIoCredentialIsPrivate -Path $credentialPath
                Write-ReleaseStatus -Message 'Local crates.io credential file exists, is ignored and is untracked.'
            }
            else { Write-ReleaseStatus -Message 'Local crates.io credential file is not present. Live publishing will stop until it is added.' -Kind WARN }
        }
        'Package' {
            $release = Get-ReleaseMetadata
            $null = Invoke-CargoPackaging -Release $release
        }
        'DryRun' { Invoke-ReleaseDryRun }
        'Publish' { Invoke-LivePublish }
        'Resume' { Invoke-ResumePublish }
        'Version' {
            if ([string]::IsNullOrWhiteSpace($Version)) { throw 'Supply VERSION, for example make cargo-crates-version VERSION=0.2.1.' }
            Invoke-VersionPreparation -NewVersion $Version
        }
        'Docs' {
            Assert-RequiredTools -Names @('pnpm')
            Invoke-WebsiteChecks
        }
    }
}
catch {
    [Console]::Error.WriteLine("Release manager stopped: $($_.Exception.Message)")
    exit 1
}
