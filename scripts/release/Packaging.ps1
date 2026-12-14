# Run verification and build consumers from the actual package archives.
function Invoke-WebsiteChecks {
    $websitePath = Join-Path $script:RepoRoot 'website'
    $pnpmArguments = @('run', 'lint')
    Invoke-RequiredProcess -FilePath 'pnpm' -ArgumentList $pnpmArguments -WorkingDirectory $websitePath -FailureMessage 'Website lint failed.' | Out-Host
    Invoke-RequiredProcess -FilePath 'pnpm' -ArgumentList @('exec', 'next', 'typegen') -WorkingDirectory $websitePath -FailureMessage 'Next.js route type generation failed.' | Out-Host
    Invoke-RequiredProcess -FilePath 'pnpm' -ArgumentList @('exec', 'tsc', '--noEmit') -WorkingDirectory $websitePath -FailureMessage 'Website TypeScript checks failed.' | Out-Host
    Invoke-RequiredProcess -FilePath 'pnpm' -ArgumentList @('run', 'build') -WorkingDirectory $websitePath -FailureMessage 'Website production build failed.' | Out-Host
}

function Invoke-RustChecks {
    $checks = @(
        @{ Name = 'Rust formatting'; Args = @('fmt', '--all', '--', '--check') },
        @{ Name = 'Workspace check'; Args = @('check', '--workspace', '--locked') },
        @{ Name = 'Clippy'; Args = @('clippy', '--workspace', '--all-targets', '--locked', '--', '-D', 'warnings') },
        @{ Name = 'Workspace tests'; Args = @('test', '--workspace', '--locked') },
        @{ Name = 'Rustdoc tests'; Args = @('test', '--workspace', '--doc', '--locked') },
        @{ Name = 'Release build'; Args = @('build', '--workspace', '--release', '--locked') },
        @{ Name = 'Rust documentation'; Args = @('doc', '--workspace', '--no-deps', '--locked') },
        @{ Name = 'Facade without default features'; Args = @('check', '-p', 'truss-rs', '--no-default-features', '--locked') },
        @{ Name = 'Messages example tests'; Args = @('test', '--manifest-path', 'examples/modular-app/Cargo.toml', '--locked') },
        @{ Name = 'Messages example build'; Args = @('build', '--manifest-path', 'examples/modular-app/Cargo.toml', '--locked') }
    )
    foreach ($check in $checks) {
        Write-ReleaseStatus -Message $check.Name -Kind INFO
        Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList $check.Args -WorkingDirectory $script:RepoRoot -FailureMessage "$($check.Name) failed." | Out-Host
    }
}

function Invoke-MinimumRustChecks {
    Assert-RequiredTools -Names @('rustup')
    $versionCheck = Get-ProcessResult -FilePath 'rustup' -ArgumentList @('run', '1.85.0', 'cargo', '--version') -WorkingDirectory $script:RepoRoot
    if ($versionCheck.ExitCode -ne 0) { throw 'Rust 1.85.0 is required for the minimum-version check. Install it with rustup toolchain install 1.85.0 and retry.' }
    $checks = @(
        @{ Arguments = @('check', '--workspace', '--locked') },
        @{ Arguments = @('test', '--workspace', '--locked') },
        @{ Arguments = @('test', '--workspace', '--doc', '--locked') },
        @{ Arguments = @('check', '-p', 'truss-rs', '--no-default-features', '--locked') },
        @{ Arguments = @('test', '--manifest-path', 'examples/modular-app/Cargo.toml', '--locked') }
    )
    foreach ($check in $checks) {
        $arguments = $check.Arguments
        Invoke-RequiredProcess -FilePath 'rustup' -ArgumentList (@('run', '1.85.0', 'cargo') + $arguments) -WorkingDirectory $script:RepoRoot -FailureMessage "Rust 1.85.0 check failed for cargo $($arguments -join ' ')." | Out-Host
    }
}

function Get-PackageArchivePath {
    param([Parameter(Mandatory)][string] $PackageName, [Parameter(Mandatory)][string] $Version, [Parameter(Mandatory)][string] $SourceRoot)
    return Join-Path $SourceRoot "target/package/$PackageName-$Version.crate"
}

function Get-LivePackageChecksum {
    param([Parameter(Mandatory)][string] $PackageName, [Parameter(Mandatory)][string] $Version)
    Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('package', '--package', $PackageName, '--registry', 'crates-io', '--locked') -WorkingDirectory $script:RepoRoot -FailureMessage "Cargo could not verify package $PackageName for publication." | Out-Host
    $archive = Get-PackageArchivePath -PackageName $PackageName -Version $Version -SourceRoot $script:RepoRoot
    return Assert-CrateArchive -ArchivePath $archive -PackageName $PackageName
}

function Assert-CrateArchive {
    param([Parameter(Mandatory)][string] $ArchivePath, [Parameter(Mandatory)][string] $PackageName)
    if (-not (Test-Path -LiteralPath $ArchivePath -PathType Leaf)) { throw "Cargo did not create expected archive '$ArchivePath'." }
    $tar = Get-Command 'tar' -ErrorAction SilentlyContinue
    if (-not $tar) { throw 'The tar utility is required to inspect Cargo package archives.' }
    $entries = Invoke-RequiredProcess -FilePath $tar.Source -ArgumentList @('-tzf', $ArchivePath) -WorkingDirectory $script:RepoRoot -FailureMessage "Could not inspect archive for $PackageName."
    if (-not ($entries | Where-Object { $_ -match '/Cargo\.toml$' })) { throw "Archive for $PackageName is missing Cargo.toml." }
    if (-not ($entries | Where-Object { $_ -match '/README\.md$' })) { throw "Archive for $PackageName is missing README.md." }
    if (-not ($entries | Where-Object { $_ -match '/LICENSE$' })) { throw "Archive for $PackageName is missing LICENSE." }
    if (-not ($entries | Where-Object { $_ -match '/src/.+\.rs$' })) { throw "Archive for $PackageName is missing Rust source files." }
    $forbidden = @($entries | Where-Object { $_ -match '(^|/)(crates-api-key\.txt|\.env(?:\.|$)|website|node_modules|\.pnpm-store|target)(/|$)' })
    if ($forbidden.Count -gt 0) { throw "Archive for $PackageName contains forbidden files: $($forbidden -join ', ')" }
    return (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Copy-ReleaseSourceSnapshot {
    param([Parameter(Mandatory)][string] $Destination)
    $excludedDirectories = @('.git', '.cargo', 'target', 'node_modules', '.pnpm-store', '.next', '.turbo', '.cache', 'coverage', 'dist', 'out', '.vercel', '.aws', '.ssh', '.azure', '.gcloud', '.codex')
    $excludedFiles = @('crates-api-key.txt', '.npmrc', '.netrc', 'credentials', 'credentials.toml', 'id_rsa', 'id_ed25519')
    [void][IO.Directory]::CreateDirectory($Destination)
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push($script:RepoRoot)
    while ($pending.Count -gt 0) {
        $sourceDirectory = $pending.Pop()
        $relativeDirectory = [IO.Path]::GetRelativePath($script:RepoRoot, $sourceDirectory)
        $destinationDirectory = if ($relativeDirectory -eq '.') { $Destination } else { Join-Path $Destination $relativeDirectory }
        [void][IO.Directory]::CreateDirectory($destinationDirectory)
        foreach ($item in Get-ChildItem -LiteralPath $sourceDirectory -Force) {
            if (($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { continue }
            if ($item.PSIsContainer) {
                if ($item.Name -in $excludedDirectories) { continue }
                $pending.Push($item.FullName)
                continue
            }
            if ($item.Name -in $excludedFiles -or $item.Name -eq '.env' -or $item.Name.StartsWith('.env.') -or $item.Extension -in @('.log', '.tmp', '.pem', '.pfx', '.key')) { continue }
            $target = Join-Path $destinationDirectory $item.Name
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

function Invoke-PackagedCliVerification {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][string] $SourceRoot)
    $cliArchive = Get-PackageArchivePath -PackageName 'truss-rs-cli' -Version $Release.Version -SourceRoot $SourceRoot
    $verificationRoot = Join-Path ([IO.Path]::GetTempPath()) ("truss-packaged-cli-" + [guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($verificationRoot)
    try {
        $unpacked = Join-Path $verificationRoot 'unpacked'
        [void][IO.Directory]::CreateDirectory($unpacked)
        $tar = (Get-Command 'tar' -ErrorAction Stop).Source
        foreach ($package in $Release.Packages) {
            $archive = Get-PackageArchivePath -PackageName $package.name -Version $Release.Version -SourceRoot $SourceRoot
            Invoke-RequiredProcess -FilePath $tar -ArgumentList @('-xzf', $archive, '-C', $unpacked) -WorkingDirectory $SourceRoot -FailureMessage "Could not extract packaged archive for $($package.name)." | Out-Null
        }
        $packageDirectory = Join-Path $unpacked "truss-rs-cli-$($Release.Version)"
        if (-not (Test-Path -LiteralPath $packageDirectory -PathType Container)) { throw 'Extracted CLI archive has an unexpected top-level directory.' }
        $installRoot = Join-Path $verificationRoot 'install'
        $buildTarget = Join-Path $verificationRoot 'cargo-target'
        $environment = @{ CARGO_TARGET_DIR = $buildTarget }
        Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('install', '--path', $packageDirectory, '--locked', '--root', $installRoot, '--force') -WorkingDirectory $SourceRoot -Environment $environment -FailureMessage 'The packaged CLI could not be installed.' | Out-Null
        $executableName = if ($IsWindows) { 'truss-rs.exe' } else { 'truss-rs' }
        $trussPath = Join-Path $installRoot "bin/$executableName"
        if (-not (Test-Path -LiteralPath $trussPath -PathType Leaf)) { throw 'The packaged CLI executable was not installed.' }
        $versionOutput = Invoke-RequiredProcess -FilePath $trussPath -ArgumentList @('--version') -WorkingDirectory $verificationRoot -FailureMessage 'The packaged CLI version command failed.'
        if (($versionOutput -join ' ') -notmatch [regex]::Escape($Release.Version)) { throw 'The packaged CLI reports a version different from the release manifest.' }
        $generatedRoot = Join-Path $verificationRoot 'generated'
        [void][IO.Directory]::CreateDirectory($generatedRoot)
        Write-ReleaseStatus -Message 'Packaged CLI generated apps with local framework package overrides' -Kind INFO
        $scriptPath = Join-Path $script:RepoRoot 'scripts/verify-generated-app.ps1'
        $arguments = @('-NoProfile', '-NonInteractive', '-File', $scriptPath, '-TrussPath', $trussPath, '-WorkingDirectory', $generatedRoot, '-WorkspaceRoot', $script:RepoRoot, '-FrameworkPackagesRoot', $unpacked, '-PackageVersion', $Release.Version, '-UseLocalPackages')
        Invoke-RequiredProcess -FilePath 'pwsh' -ArgumentList $arguments -WorkingDirectory $script:RepoRoot -Environment $environment | Out-Host
        $msrvRoot = Join-Path $verificationRoot 'generated-msrv'
        [void][IO.Directory]::CreateDirectory($msrvRoot)
        $msrvEnvironment = @{ CARGO_TARGET_DIR = $buildTarget; RUSTUP_TOOLCHAIN = '1.85.0' }
        $msrvArguments = @('-NoProfile', '-NonInteractive', '-File', $scriptPath, '-TrussPath', $trussPath, '-WorkingDirectory', $msrvRoot, '-WorkspaceRoot', $script:RepoRoot, '-FrameworkPackagesRoot', $unpacked, '-PackageVersion', $Release.Version, '-UseLocalPackages')
        Invoke-RequiredProcess -FilePath 'pwsh' -ArgumentList $msrvArguments -WorkingDirectory $script:RepoRoot -Environment $msrvEnvironment | Out-Host
    }
    finally {
        if (Test-Path -LiteralPath $verificationRoot -PathType Container) {
            $resolved = (Resolve-Path -LiteralPath $verificationRoot).Path
            $tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
            if (-not $resolved.StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase) -or (Split-Path -Leaf $resolved) -notlike 'truss-packaged-cli-*') {
                throw 'Refusing to remove packaged-CLI verification files outside their dedicated temporary directory.'
            }
            Remove-Item -LiteralPath $resolved -Recurse -Force
        }
    }
}

function Invoke-CargoPackaging {
    param([Parameter(Mandatory)][psobject] $Release)
    Write-ReleaseSection -Title 'Build and inspect package archives'
    $tempBase = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    $packageRoot = Join-Path $tempBase ("truss-package-snapshot-" + [guid]::NewGuid().ToString('N'))
    $snapshot = Join-Path $packageRoot 'source'
    [void][IO.Directory]::CreateDirectory($packageRoot)
    try {
        # Cargo cannot verify unpublished workspace dependencies against crates.io.
        # The extracted archives are compiled below with local overrides instead.
        Copy-ReleaseSourceSnapshot -Destination $snapshot
        Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('package', '--workspace', '--locked', '--no-verify') -WorkingDirectory $snapshot | Out-Host
        $checksums = [ordered]@{}
        foreach ($package in $Release.Packages) {
            $archive = Get-PackageArchivePath -PackageName $package.name -Version $Release.Version -SourceRoot $snapshot
            $checksums[$package.name] = Assert-CrateArchive -ArchivePath $archive -PackageName $package.name
            Write-ReleaseStatus -Message "$($package.name) archive inspected ($($checksums[$package.name].Substring(0, 12)))"
            if ($package.name -eq 'truss-rs-cli') {
                $entries = Invoke-RequiredProcess -FilePath (Get-Command 'tar' -ErrorAction Stop).Source -ArgumentList @('-tzf', $archive) -WorkingDirectory $snapshot -FailureMessage 'Could not inspect CLI templates in the package archive.'
                foreach ($template in @('src/templates/modular/', 'src/templates/starter/')) {
                    if (-not ($entries | Where-Object { $_ -match ('/' + [regex]::Escape($template.TrimEnd('/')) + '/') })) { throw "The CLI archive is missing embedded template files under $template." }
                }
            }
        }
        Invoke-PackagedCliVerification -Release $Release -SourceRoot $snapshot
        return $checksums
    }
    finally {
        if (Test-Path -LiteralPath $packageRoot -PathType Container) {
            $resolved = (Resolve-Path -LiteralPath $packageRoot).Path
            if (-not $resolved.StartsWith($tempBase, [StringComparison]::OrdinalIgnoreCase) -or (Split-Path -Leaf $resolved) -notlike 'truss-package-snapshot-*') {
                throw 'Refusing to remove package snapshot files outside their dedicated temporary directory.'
            }
            Remove-Item -LiteralPath $resolved -Recurse -Force
        }
    }
}

function Invoke-CompleteVerification {
    param([Parameter(Mandatory)][psobject] $Release)
    Invoke-RustChecks
    Invoke-MinimumRustChecks
    $checksums = Invoke-CargoPackaging -Release $Release
    Invoke-WebsiteChecks
    return $checksums
}
