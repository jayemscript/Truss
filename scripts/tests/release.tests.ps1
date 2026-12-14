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
    $state = New-ReleaseProgress -Release $release -Commit 'synthetic-commit' -Checksums $checksums
    if ($state.PSObject.Properties.Name -contains 'Token') { throw 'Release state must never contain credentials.' }
    Save-ReleaseState -State $state
    $loaded = Read-ReleaseState -Version $release.Version
    Assert-ReleaseProgress -State $loaded -Release $release -Commit 'synthetic-commit' -Checksums $checksums
    Assert-Throws { Assert-ReleaseProgress -State $loaded -Release $release -Commit 'different-commit' -Checksums $checksums } 'different-commit'
    $changedChecksums = [ordered]@{ 'truss-rs-core' = 'changed'; 'truss-rs-axum' = 'b'; 'truss-rs' = 'c'; 'truss-rs-cli' = 'd' }
    Assert-Throws { Assert-ReleaseProgress -State $loaded -Release $release -Commit 'synthetic-commit' -Checksums $changedChecksums } 'differs'
}
finally {
    $env:LOCALAPPDATA = $oldLocalAppData
    if (Test-Path -LiteralPath $testLocalAppData -PathType Container) { Remove-Item -LiteralPath $testLocalAppData -Recurse -Force }
}

$proposalTestRoot = Join-Path ([IO.Path]::GetTempPath()) ("truss-status-test-" + [guid]::NewGuid().ToString('N'))
$oldLocalAppData = $env:LOCALAPPDATA
$env:LOCALAPPDATA = $proposalTestRoot
try {
    $proposalState = New-ReleaseProgress -Release $release -Commit 'synthetic-commit' -Checksums $checksums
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
$script:MockPublishOrder = [Collections.Generic.List[string]]::new()
$script:MockTagPushed = $false
$script:MockGithubCreated = $false
$script:MockCliVerified = $false
$script:MockFailureBefore = $null

function Get-ReleaseRegistryPackageState { param($Package, $Release, $ExpectedChecksum) return ($script:MockRegistry[$Package.name] -eq $ExpectedChecksum) }
function Invoke-CargoPublish {
    param($PackageName, $Token)
    $script:MockPublishOrder.Add($PackageName)
    if ($PackageName -eq $script:MockFailureBefore) { throw '403 unauthorized synthetic failure' }
    $script:MockRegistry[$PackageName] = $state.PackageChecksums.PSObject.Properties[$PackageName].Value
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
    PackageChecksums = [pscustomobject]@{ 'truss-rs-core' = 'a'; 'truss-rs-axum' = 'b'; 'truss-rs' = 'c'; 'truss-rs-cli' = 'd' }
    PublishedPackages = @()
    CliVerified = $false
    TagPushed = $false
    GithubReleaseCreated = $false
}
Invoke-ReleaseSequence -Release $release -State $state -Token 'synthetic-token-never-logged'
if (($script:MockPublishOrder -join ',') -ne ($script:OfficialPackages -join ',')) { throw 'Packages were not published in dependency order.' }
if (@($state.PublishedPackages).Count -ne 4 -or -not $script:MockCliVerified -or -not $script:MockTagPushed -or -not $script:MockGithubCreated) { throw 'The mocked release sequence did not complete every operation.' }

$script:MockRegistry = @{}
$script:MockPublishOrder.Clear()
$script:MockFailureBefore = 'truss-rs'
$script:MockCliVerified = $false
$script:MockTagPushed = $false
$script:MockGithubCreated = $false
$interruptedState = [pscustomobject]@{
    Version = $release.Version; Tag = $release.Tag; Title = $release.Title; Notes = $release.Notes; Commit = 'synthetic-commit'
    PackageChecksums = [pscustomobject]@{ 'truss-rs-core' = 'a'; 'truss-rs-axum' = 'b'; 'truss-rs' = 'c'; 'truss-rs-cli' = 'd' }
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
    PackageChecksums = [pscustomobject]@{ 'truss-rs-core' = 'a'; 'truss-rs-axum' = 'b'; 'truss-rs' = 'c'; 'truss-rs-cli' = 'd' }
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
