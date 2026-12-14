$ErrorActionPreference = 'Stop'
foreach ($module in @('Common.ps1', 'Validation.ps1', 'Packaging.ps1', 'Recovery.ps1', 'GitHub.ps1', 'Publishing.ps1')) {
    . (Join-Path $PSScriptRoot "../release/$module")
}

$snapshotTestRoot = Join-Path ([IO.Path]::GetTempPath()) ("truss-snapshot-test-" + [guid]::NewGuid().ToString('N'))
try {
    Copy-ReleaseSourceSnapshot -Destination $snapshotTestRoot
    foreach ($requiredPath in @('Cargo.toml', 'Cargo.lock', 'crates/truss-rs-core/src/lib.rs', 'scripts/release.ps1')) {
        if (-not (Test-Path -LiteralPath (Join-Path $snapshotTestRoot $requiredPath))) { throw "Source snapshot omitted required file '$requiredPath'." }
    }
    foreach ($excludedPath in @('.git', 'target', 'crates-api-key.txt', 'website/node_modules', 'website/.pnpm-store')) {
        if (Test-Path -LiteralPath (Join-Path $snapshotTestRoot $excludedPath)) { throw "Source snapshot unexpectedly copied '$excludedPath'." }
    }
}
finally {
    if (Test-Path -LiteralPath $snapshotTestRoot -PathType Container) { Remove-Item -LiteralPath $snapshotTestRoot -Recurse -Force }
}

function Assert-Throws {
    param([scriptblock] $Action, [string] $ExpectedText)
    try { & $Action; throw "Expected an error containing '$ExpectedText'." }
    catch { if ($_.Exception.Message -notlike "*$ExpectedText*") { throw } }
}

# Put recovery state in a disposable test directory, never in the user's normal release state.
$oldLocalAppData = $env:LOCALAPPDATA
$testLocalAppData = Join-Path ([IO.Path]::GetTempPath()) ("truss-release-test-" + [guid]::NewGuid().ToString('N'))
$env:LOCALAPPDATA = $testLocalAppData
try {
    $release = [pscustomobject]@{
        Version = '9.8.7'
        Tag = 'v9.8.7'
        Title = 'Truss v9.8.7 — Synthetic test'
        Notes = 'Synthetic release notes.'
        Packages = @(@{ name = 'truss-rs-core' }, @{ name = 'truss-rs-axum' }, @{ name = 'truss-rs' }, @{ name = 'truss-rs-cli' })
    }
    $checksums = [ordered]@{ 'truss-rs-core' = 'a'; 'truss-rs-axum' = 'b'; 'truss-rs' = 'c'; 'truss-rs-cli' = 'd' }
    # Check live package flags without starting Cargo or writing an archive.
    $script:PackageArguments = @()
    function Invoke-RequiredProcess {
        param($FilePath, [string[]] $ArgumentList, $WorkingDirectory, $FailureMessage)
        $script:PackageArguments = $ArgumentList
    }
    function Get-PackageArchivePath { param($PackageName, $Version, $SourceRoot) return 'synthetic-package.crate' }
    function Assert-CrateArchive { param($ArchivePath, $PackageName) return ('a' * 64) }
    $liveChecksum = Get-LivePackageChecksum -PackageName 'truss-rs-core' -Version $release.Version
    if ($liveChecksum -ne ('a' * 64) -or $script:PackageArguments -notcontains '--registry' -or $script:PackageArguments -notcontains 'crates-io' -or $script:PackageArguments -notcontains '--locked' -or $script:PackageArguments -contains '--no-verify' -or $script:PackageArguments -contains '--allow-dirty') {
        throw 'Live packaging must use verified, locked Cargo packaging for crates.io.'
    }
    $state = New-ReleaseProgress -Release $release -Commit 'synthetic-commit'
    if ($state.SchemaVersion -ne 2 -or @($state.PackageChecksums.PSObject.Properties).Count -ne 0) { throw 'New release progress must start with no assumed package checksums.' }
    if ($state.PSObject.Properties.Name -contains 'Token') { throw 'Release state must never contain credentials.' }
    Save-ReleaseState -State $state
    $loaded = Read-ReleaseState -Version $release.Version
    Assert-ReleaseProgress -State $loaded -Release $release -Commit 'synthetic-commit'
    Assert-Throws { Assert-ReleaseProgress -State $loaded -Release $release -Commit 'different-commit' } 'different-commit'
    $legacyPath = Get-ReleaseStatePath -Version $release.Version
    $legacyState = [pscustomobject]@{ SchemaVersion = 1; Version = $release.Version; PublishedPackages = @() }
    Save-ReleaseState -State $legacyState
    Archive-ObsoleteReleaseProgress -Version $release.Version
    if (Test-Path -LiteralPath $legacyPath) { throw 'The obsolete empty checkpoint was not archived.' }
    $archivedState = @(Get-ChildItem -LiteralPath (Split-Path -Parent $legacyPath) -File -Filter '9.8.7.json.schema1-*')
    if ($archivedState.Count -ne 1) { throw 'The obsolete checkpoint archive was not preserved.' }
    Save-ReleaseState -State ([pscustomobject]@{ SchemaVersion = 1; Version = $release.Version; PublishedPackages = @('truss-rs-core') })
    Assert-Throws { Archive-ObsoleteReleaseProgress -Version $release.Version } 'inspect the saved state'
}
finally {
    $env:LOCALAPPDATA = $oldLocalAppData
    if (Test-Path -LiteralPath $testLocalAppData -PathType Container) { Remove-Item -LiteralPath $testLocalAppData -Recurse -Force }
}

$proposalTestRoot = Join-Path ([IO.Path]::GetTempPath()) ("truss-status-test-" + [guid]::NewGuid().ToString('N'))
$oldLocalAppData = $env:LOCALAPPDATA
$env:LOCALAPPDATA = $proposalTestRoot
try {
    $proposalState = New-ReleaseProgress -Release $release -Commit 'synthetic-commit'
    $proposalPath = Write-PostPublishStatusProposal -Release $release -State $proposalState
    $proposal = Get-Content -LiteralPath $proposalPath -Raw | ConvertFrom-Json
    if ($proposal.status -ne 'Published' -or $proposal.version -ne $release.Version -or @($proposal.publishedPackages).Count -ne 4) {
        throw 'Post-publication website status proposal did not match the public status schema.'
    }
}
finally {
    $env:LOCALAPPDATA = $oldLocalAppData
    if (Test-Path -LiteralPath $proposalTestRoot -PathType Container) { Remove-Item -LiteralPath $proposalTestRoot -Recurse -Force }
}

# Replace external operations with in-memory fakes to cover order and uncertain upload recovery.
$script:MockRegistry = @{}
$script:MockChecksumOverrides = @{}
$script:MockPublishOrder = [Collections.Generic.List[string]]::new()
$script:MockTagPushed = $false
$script:MockGithubCreated = $false
$script:MockCliVerified = $false
$script:MockFailureBefore = $null

function Get-ReleaseRegistryPackageState {
    param($Package, $Release, $ExpectedChecksum)
    if (-not $script:MockRegistry.ContainsKey($Package.name)) { return $false }
    if ($script:MockRegistry[$Package.name] -ne $ExpectedChecksum) { throw 'Registry package checksum differs from the saved release archive.' }
    return $true
}
function Get-LivePackageChecksum {
    param($PackageName, $Version)
    if ($script:MockChecksumOverrides.ContainsKey($PackageName)) { return $script:MockChecksumOverrides[$PackageName] }
    return [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($PackageName))).ToLowerInvariant()
}
function Invoke-CargoPublish {
    param($PackageName, $Token)
    $script:MockPublishOrder.Add($PackageName)
    if ($PackageName -eq $script:MockFailureBefore) { throw '403 unauthorized synthetic failure' }
    $checksum = $state.PackageChecksums.PSObject.Properties[$PackageName].Value
    if ($checksum -notmatch '\A[0-9a-f]{64}\z') { throw 'A live archive checksum was not saved before publishing.' }
    $script:MockRegistry[$PackageName] = $checksum
    if ($PackageName -eq 'truss-rs-axum') { throw 'Synthetic timeout after accepted upload.' }
}
function Wait-ForRegistryPackage { param($Package, $Release, $ExpectedChecksum) if (-not (Get-ReleaseRegistryPackageState $Package $Release $ExpectedChecksum)) { throw 'Synthetic registry check failed.' } }
function Add-PublishedPackage {
    param($State, $PackageName)
    if (@($State.PublishedPackages) -notcontains $PackageName) { $State.PublishedPackages = @($State.PublishedPackages) + $PackageName }
}
function Update-ReleaseProgress { param($State) }
function Invoke-PublishedCliVerification { param($Release, $State) $script:MockCliVerified = $true }
function Ensure-ReleaseTagPushed { param($State) $script:MockTagPushed = $true }
function Ensure-GithubRelease { param($State) $script:MockGithubCreated = $true }
function Write-PostPublishStatusProposal { param($Release, $State) return 'synthetic-status-draft.json' }

$state = [pscustomobject]@{
    Version = $release.Version
    Tag = $release.Tag
    Title = $release.Title
    Notes = $release.Notes
    Commit = 'synthetic-commit'
    PackageChecksums = [pscustomobject]@{}
    PublishedPackages = @()
    CliVerified = $false
    TagPushed = $false
    GithubReleaseCreated = $false
}
Invoke-ReleaseSequence -Release $release -State $state -Token 'synthetic-token-never-logged'
if (($script:MockPublishOrder -join ',') -ne ($script:OfficialPackages -join ',')) { throw 'Packages were not published in dependency order.' }
if (@($state.PublishedPackages).Count -ne 4 -or -not $script:MockCliVerified -or -not $script:MockTagPushed -or -not $script:MockGithubCreated) { throw 'The mocked release sequence did not complete every operation.' }
if (@($state.PackageChecksums.PSObject.Properties).Count -ne 4) { throw 'Live archive checksums were not saved for all packages.' }

$script:MockChecksumOverrides['truss-rs-core'] = 'changed-local-archive'
Assert-Throws { Invoke-ReleaseSequence -Release $release -State $state -Token 'synthetic-token-never-logged' } 'differs from the checksum saved'
$script:MockChecksumOverrides.Clear()

$mismatchState = [pscustomobject]@{
    Version = $release.Version; Tag = $release.Tag; Title = $release.Title; Notes = $release.Notes; Commit = 'synthetic-commit'
    PackageChecksums = [pscustomobject]@{ 'truss-rs-core' = (Get-LivePackageChecksum -PackageName 'truss-rs-core' -Version $release.Version) }
    PublishedPackages = @('truss-rs-core'); CliVerified = $false; TagPushed = $false; GithubReleaseCreated = $false
}
$script:MockRegistry['truss-rs-core'] = 'different-archive-checksum'
Assert-Throws { Invoke-ReleaseSequence -Release $release -State $mismatchState -Token 'synthetic-token-never-logged' } 'checksum differs'

$script:MockRegistry = @{}
$script:MockPublishOrder.Clear()
$script:MockFailureBefore = 'truss-rs'
$script:MockCliVerified = $false
$script:MockTagPushed = $false
$script:MockGithubCreated = $false
$interruptedState = [pscustomobject]@{
    Version = $release.Version; Tag = $release.Tag; Title = $release.Title; Notes = $release.Notes; Commit = 'synthetic-commit'
    PackageChecksums = [pscustomobject]@{}
    PublishedPackages = @(); CliVerified = $false; TagPushed = $false; GithubReleaseCreated = $false
}
try { Invoke-ReleaseSequence -Release $release -State $interruptedState -Token 'synthetic-token-never-logged'; throw 'Expected the synthetic interruption.' }
catch { if ($_.Exception.Message -notmatch 'rejected the configured API token') { throw } }
if (@($interruptedState.PublishedPackages).Count -ne 2) { throw 'The release did not save both verified uploads before interruption.' }

$script:MockPublishOrder.Clear()
$script:MockFailureBefore = $null
Invoke-ReleaseSequence -Release $release -State $interruptedState -Token 'synthetic-token-never-logged'
if (($script:MockPublishOrder -join ',') -ne 'truss-rs,truss-rs-cli') { throw 'Resume did not skip the two checksum-verified packages.' }
if (@($interruptedState.PublishedPackages).Count -ne 4) { throw 'Resume did not record every verified package.' }

$script:AuthFailureWaitCalls = 0
function Invoke-CargoPublish { param($PackageName, $Token) throw '403 unauthorized synthetic failure' }
function Wait-ForRegistryPackage { param($Package, $Release, $ExpectedChecksum) $script:AuthFailureWaitCalls++ }
$script:MockRegistry = @{}
$authFailureState = [pscustomobject]@{
    Version = $release.Version; Tag = $release.Tag; Title = $release.Title; Notes = $release.Notes; Commit = 'synthetic-commit'
    PackageChecksums = [pscustomobject]@{}
    PublishedPackages = @(); CliVerified = $false; TagPushed = $false; GithubReleaseCreated = $false
}
try { Invoke-ReleaseSequence -Release $release -State $authFailureState -Token 'synthetic-token-never-logged'; throw 'Expected authentication failure to stop publication.' }
catch {
    if ($_.Exception.Message -notmatch 'rejected the configured API token') { throw }
    if ($_.Exception.Message -match 'synthetic-token-never-logged') { throw 'Authentication failure exposed a synthetic token.' }
}
if ($script:AuthFailureWaitCalls -ne 0) { throw 'Authentication failure incorrectly waited for registry indexing.' }

$script:DryRunMutationCalls = 0
function Get-ReleaseMetadata { return $release }
function Assert-RequiredTools { param([string[]] $Names) }
function Invoke-CompleteVerification { param($Release) return $checksums }
function Assert-RegistryPreflight { param($Release, [switch] $AllowPublished) }
function Show-ReleaseSummary { param($Release, $Mode) }
function Invoke-CargoPublish { param($PackageName, $Token) $script:DryRunMutationCalls++ }
function Ensure-ReleaseTagPushed { param($State) $script:DryRunMutationCalls++ }
function Ensure-GithubRelease { param($State) $script:DryRunMutationCalls++ }
function Invoke-PublishedCliVerification { param($Release, $State) $script:DryRunMutationCalls++ }
Invoke-ReleaseDryRun
if ($script:DryRunMutationCalls -ne 0) { throw 'The dry run attempted a mocked external mutation.' }

Write-Host 'Synthetic release-state, package-order and registry-timeout recovery tests passed.'
