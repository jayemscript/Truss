# Check package metadata and live-release prerequisites.
function Get-CargoMetadata {
    $jsonLines = Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('metadata', '--format-version', '1', '--no-deps', '--locked') -WorkingDirectory $script:RepoRoot -FailureMessage 'Cargo metadata validation failed.'
    try { return ($jsonLines -join "`n") | ConvertFrom-Json }
    catch { throw 'Cargo metadata returned invalid JSON.' }
}

function Get-ReleaseMetadata {
    $metadata = Get-CargoMetadata
    $packagesByName = @{}
    foreach ($package in $metadata.packages) { $packagesByName[$package.name] = $package }
    foreach ($name in $script:OfficialPackages) {
        if (-not $packagesByName.ContainsKey($name)) { throw "Official package '$name' is missing from the Cargo workspace." }
    }
    $unexpected = @($packagesByName.Keys | Where-Object { $_ -notin $script:OfficialPackages })
    if ($unexpected.Count -gt 0) { throw "Unexpected publishable workspace packages: $($unexpected -join ', '). Update the release package list deliberately." }

    $versions = @($script:OfficialPackages | ForEach-Object { $packagesByName[$_].version } | Select-Object -Unique)
    if ($versions.Count -ne 1) {
        $versionDetails = @($script:OfficialPackages | ForEach-Object { "$($_)=$($packagesByName[$_].version)" }) -join ', '
        throw "Official package versions do not match: $versionDetails"
    }
    $version = $versions[0]
    if ($version -notmatch '\A\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?\z') { throw "Workspace release version '$version' is not valid semantic versioning." }

    foreach ($name in $script:OfficialPackages) {
        $package = $packagesByName[$name]
        if ([string]::IsNullOrWhiteSpace($package.description)) { throw "Package '$name' has no description." }
        if ($package.license -ne 'Apache-2.0') { throw "Package '$name' must declare the Apache-2.0 license." }
        if ($package.repository -ne 'https://github.com/jayemscript/Truss') { throw "Package '$name' has an unexpected repository URL." }
        if ($package.documentation -ne "https://docs.rs/$name") { throw "Package '$name' must link to https://docs.rs/$name." }
        if (@($package.keywords).Count -eq 0 -or @($package.categories).Count -eq 0) { throw "Package '$name' needs at least one crates.io keyword and category." }
        if ([string]::IsNullOrWhiteSpace($package.readme)) { throw "Package '$name' does not declare a README." }
        $manifestDirectory = Split-Path -Parent $package.manifest_path
        $readme = if ([IO.Path]::IsPathRooted($package.readme)) { $package.readme } else { Join-Path $manifestDirectory $package.readme }
        if (-not (Test-Path -LiteralPath $readme -PathType Leaf)) { throw "Package '$name' is missing its README at '$readme'." }
    }

    foreach ($exampleManifest in @('examples/messages-feature/Cargo.toml', 'examples/modular-app/Cargo.toml')) {
        $manifestPath = Join-Path $script:RepoRoot $exampleManifest
        $manifestText = [IO.File]::ReadAllText($manifestPath)
        if ($manifestText -notmatch '(?m)^publish\s*=\s*false\s*$') { throw "Example package '$exampleManifest' must keep publish = false." }
    }

    $changelog = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'CHANGELOG.md'))
    $headingPattern = '(?m)^##\s+\[' + [regex]::Escape($version) + '\](?:\s*-\s*(?:\d{4}-\d{2}-\d{2}|Unreleased))?\s*(?:[—-]\s*(?<title>.+))?\s*$'
    $match = [regex]::Match($changelog, $headingPattern)
    if (-not $match.Success) { throw "CHANGELOG.md needs a versioned heading for [$version]." }
    $afterHeading = $changelog.Substring($match.Index + $match.Length)
    $nextHeading = [regex]::Match($afterHeading, '(?m)^##\s+')
    $notes = if ($nextHeading.Success) { $afterHeading.Substring(0, $nextHeading.Index).Trim() } else { $afterHeading.Trim() }
    $plannedTitle = [regex]::Match($notes, '(?m)^\*\*Planned release title\*\*\s*(?<title>.+?)\s*$')
    $titleText = if ($plannedTitle.Success) { $plannedTitle.Groups['title'].Value.Trim() } else { "Truss v$version — $($match.Groups['title'].Value.Trim())" }
    if ([string]::IsNullOrWhiteSpace($titleText)) { throw "The [$version] changelog section must include a planned release title or a title suffix on its heading." }
    $expectedTitlePrefix = "Truss v$version"
    if (-not $titleText.StartsWith($expectedTitlePrefix, [StringComparison]::Ordinal)) { throw "The [$version] release title must start with '$expectedTitlePrefix'." }
    if ($plannedTitle.Success) { $notes = [regex]::Replace($notes, '(?m)^\*\*Planned release title\*\*\s*.+?\s*(?:\r?\n|$)', '').Trim() }
    if ([string]::IsNullOrWhiteSpace($notes)) { throw "CHANGELOG.md has no release notes under [$version]." }
    if ($titleText -match '(?i)\bTODO\b' -or $notes -match '(?i)\bTODO\b') { throw "The [$version] release title and notes still contain TODO placeholders." }

    return [pscustomobject]@{
        Version = $version
        Tag = "v$version"
        Title = $titleText
        Notes = $notes
        Packages = @($script:OfficialPackages | ForEach-Object { $packagesByName[$_] })
        Metadata = $metadata
    }
}

function Assert-LiveRepositoryState {
    $branch = (Invoke-GitReadOnly -ArgumentList @('branch', '--show-current')).Output -join ''
    if ($branch -ne 'main') { throw "Live publishing is allowed only from branch 'main'. Current branch is '$branch'." }
    $status = (Invoke-GitReadOnly -ArgumentList @('status', '--porcelain', '--untracked-files=normal')).Output
    if ($status.Count -gt 0 -and -not [string]::IsNullOrWhiteSpace(($status -join ''))) { throw 'Live publishing requires a clean working tree. Commit or remove the listed changes before publishing.' }
    $commit = (Invoke-GitReadOnly -ArgumentList @('rev-parse', 'HEAD')).Output -join ''
    if ([string]::IsNullOrWhiteSpace($commit)) { throw 'Could not determine the release commit.' }
    $remoteLine = (Invoke-GitReadOnly -ArgumentList @('ls-remote', 'origin', 'refs/heads/main')).Output -join ''
    $remoteCommit = ($remoteLine -split '\s+')[0]
    if ([string]::IsNullOrWhiteSpace($remoteCommit)) { throw 'Could not read origin/main. Check the remote and network connection.' }
    if ($commit -ne $remoteCommit) { throw "Live publishing requires HEAD to match origin/main. Local commit is $commit and origin/main is $remoteCommit." }
    return $commit
}

function Get-RegistryVersion {
    param([Parameter(Mandatory)][string] $PackageName, [Parameter(Mandatory)][string] $Version)
    try {
        $response = Invoke-RestMethod -Method Get -Uri "https://crates.io/api/v1/crates/$PackageName/$Version" -Headers @{ 'User-Agent' = 'Truss release manager (https://github.com/jayemscript/Truss)' } -TimeoutSec 20
        return $response.version
    }
    catch {
        if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) { return $null }
        throw "Could not verify crates.io state for $PackageName $Version. Retry after checking the registry connection."
    }
}

function Assert-RegistryPreflight {
    param([Parameter(Mandatory)][psobject] $Release, [switch] $AllowPublished)
    foreach ($package in $Release.Packages) {
        $published = Get-RegistryVersion -PackageName $package.name -Version $Release.Version
        if ($published -and -not $AllowPublished) { throw "Registry already contains $($package.name) $($Release.Version). Refusing to overwrite or treat it as a new release." }
        if (-not $published) { Write-ReleaseStatus -Message "$($package.name) $($Release.Version) is available" -Kind INFO }
    }
}

function Assert-ReleaseTagAndGithubState {
    param([Parameter(Mandatory)][psobject] $Release)
    $localTag = Invoke-GitReadOnly -ArgumentList @('show-ref', '--verify', '--quiet', "refs/tags/$($Release.Tag)") -AllowedExitCodes @(0, 1)
    if ($localTag.ExitCode -eq 0) { throw "Local tag '$($Release.Tag)' already exists. Resolve the conflict before publishing." }
    $tagResult = Invoke-GitReadOnly -ArgumentList @('ls-remote', '--tags', 'origin', "refs/tags/$($Release.Tag)") -AllowedExitCodes @(0, 2)
    if (-not [string]::IsNullOrWhiteSpace(($tagResult.Output -join ''))) { throw "Remote tag '$($Release.Tag)' already exists. Resume the matching release or resolve the conflict manually." }
    $releaseResult = Get-ProcessResult -FilePath 'gh' -ArgumentList @('release', 'view', $Release.Tag, '--repo', $script:RepositorySlug, '--json', 'tagName,title') -WorkingDirectory $script:RepoRoot -Environment @{ GH_PROMPT_DISABLED = '1' }
    if ($releaseResult.ExitCode -eq 0) { throw "A GitHub Release for '$($Release.Tag)' already exists. Resume the matching release or resolve the conflict manually." }
    $message = $releaseResult.Output -join ' '
    if ($message -notmatch '(?i)release not found|HTTP 404|not found') { throw "Could not check GitHub Release state for '$($Release.Tag)'. Verify GitHub CLI access and network connectivity." }
}

function Test-CrateNameAvailable {
    param([Parameter(Mandatory)][string] $PackageName)
    try {
        $null = Invoke-RestMethod -Method Get -Uri "https://crates.io/api/v1/crates/$PackageName" -Headers @{ 'User-Agent' = 'Truss release manager (https://github.com/jayemscript/Truss)' } -TimeoutSec 20
        return $false
    }
    catch {
        if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 404) { return $true }
        throw "Could not verify whether crate name '$PackageName' is available on crates.io."
    }
}

function Assert-CrateNameOwnership {
    param([Parameter(Mandatory)][string] $PackageName, [Parameter(Mandatory)][string] $Token)
    if (Test-CrateNameAvailable -PackageName $PackageName) { return }
    $owners = Get-ProcessResult -FilePath 'cargo' -ArgumentList @('owner', '--list', '--registry', 'crates-io', $PackageName) -WorkingDirectory $script:RepoRoot -Environment @{ CARGO_REGISTRY_TOKEN = $Token; CARGO_REGISTRY_CREDENTIAL_PROVIDER = 'cargo:token' } -RedactValue $Token
    if ($owners.ExitCode -ne 0) { throw "Crate '$PackageName' already exists and the configured API token cannot access its owner list. Refusing to publish." }
    Write-ReleaseStatus -Message "Existing crate '$PackageName' owner access verified with the configured API token." -Kind INFO
}

function Assert-ReleaseTools {
    Assert-RequiredTools -Names @('cargo', 'git', 'gh')
    $ghAuth = Get-ProcessResult -FilePath 'gh' -ArgumentList @('auth', 'status') -WorkingDirectory $script:RepoRoot -Environment @{ GH_PROMPT_DISABLED = '1' }
    if ($ghAuth.ExitCode -ne 0) { throw 'GitHub CLI is not authenticated. Run gh auth login before a live release.' }
    $gitAuth = Get-ProcessResult -FilePath 'git' -ArgumentList @('ls-remote', '--exit-code', 'origin', 'HEAD') -WorkingDirectory $script:RepoRoot -Environment @{ GIT_TERMINAL_PROMPT = '0'; GIT_SSH_COMMAND = 'ssh -o BatchMode=yes'; GCM_INTERACTIVE = 'never' }
    if ($gitAuth.ExitCode -ne 0) { throw 'Git cannot read the origin remote. Configure authenticated Git access before a live release.' }
}
