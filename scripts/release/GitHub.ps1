# Push the annotated tag and create its GitHub Release without prompts.
function Get-RemoteTagCommit {
    param([Parameter(Mandatory)][string] $Tag)
    $result = Invoke-GitReadOnly -ArgumentList @('ls-remote', '--tags', 'origin', "refs/tags/$Tag", "refs/tags/$Tag^{}")
    if ([string]::IsNullOrWhiteSpace(($result.Output -join ''))) { return $null }
    $peeled = $result.Output | Where-Object { $_ -match "refs/tags/$([regex]::Escape($Tag))\^\{\}$" } | Select-Object -First 1
    if (-not $peeled) { throw "Remote tag '$Tag' is not annotated or its target could not be verified." }
    return ($peeled -split '\s+')[0]
}

function Ensure-ReleaseTagPushed {
    param([Parameter(Mandatory)][psobject] $State)
    $remoteCommit = Get-RemoteTagCommit -Tag $State.Tag
    if ($remoteCommit -and $remoteCommit -ne $State.Commit) { throw "Remote tag '$($State.Tag)' points to $remoteCommit, expected $($State.Commit). Refusing to overwrite it." }
    if (-not $remoteCommit) {
        $localTag = Invoke-GitReadOnly -ArgumentList @('rev-parse', '--verify', "refs/tags/$($State.Tag)^{commit}") -AllowedExitCodes @(0, 1, 128)
        if ($localTag.ExitCode -eq 0) {
            $localCommit = ($localTag.Output -join '').Trim()
            if ($localCommit -ne $State.Commit) { throw "Local tag '$($State.Tag)' points to $localCommit, expected $($State.Commit). Refusing to overwrite it." }
        }
        else {
            Invoke-RequiredProcess -FilePath 'git' -ArgumentList @('tag', '--annotate', $State.Tag, $State.Commit, '--message', $State.Title) -WorkingDirectory $script:RepoRoot -FailureMessage "Could not create annotated tag '$($State.Tag)'." | Out-Host
        }
        Invoke-RequiredProcess -FilePath 'git' -ArgumentList @('push', 'origin', "refs/tags/$($State.Tag)") -WorkingDirectory $script:RepoRoot -Environment @{ GIT_TERMINAL_PROMPT = '0'; GIT_SSH_COMMAND = 'ssh -o BatchMode=yes'; GCM_INTERACTIVE = 'never' } -FailureMessage "Could not push tag '$($State.Tag)'." | Out-Host
        $remoteCommit = Get-RemoteTagCommit -Tag $State.Tag
        if ($remoteCommit -ne $State.Commit) { throw "Remote tag '$($State.Tag)' could not be verified at the recorded release commit." }
    }
    $State.TagPushed = $true
    Update-ReleaseProgress -State $State
}

function Get-GithubReleaseNotesPath {
    param([Parameter(Mandatory)][psobject] $State)
    $path = Join-Path (Get-ReleaseStateDirectory) "$($State.Tag)-release-notes.md"
    $packages = @($script:OfficialPackages | ForEach-Object { "- [$($_)](https://crates.io/crates/$($_)/$($State.Version))" }) -join "`n"
    $content = @(
        $State.Notes.Trim(),
        '',
        '## Installation',
        '',
        '```powershell',
        'cargo install truss-rs-cli --locked',
        '```',
        '',
        '## Create an application',
        '',
        '```powershell',
        'truss-rs new my-api',
        'cd my-api',
        'truss-rs generate module messages',
        'cargo run',
        '```',
        '',
        '## Published packages',
        '',
        $packages,
        ''
    ) -join "`n"
    [IO.File]::WriteAllText($path, $content, [Text.UTF8Encoding]::new($false))
    return $path
}

function Ensure-GithubRelease {
    param([Parameter(Mandatory)][psobject] $State)
    $notesPath = Get-GithubReleaseNotesPath -State $State
    $expectedBody = ([IO.File]::ReadAllText($notesPath) -replace "`r`n", "`n").Trim()
    $view = Get-ProcessResult -FilePath 'gh' -ArgumentList @('release', 'view', $State.Tag, '--repo', $script:RepositorySlug, '--json', 'tagName,name') -WorkingDirectory $script:RepoRoot -Environment @{ GH_PROMPT_DISABLED = '1' }
    if ($view.ExitCode -eq 0) {
        try { $existing = ($view.Output -join "`n") | ConvertFrom-Json }
        catch { throw "Could not interpret the existing GitHub Release for '$($State.Tag)'." }
        if ($existing.tagName -ne $State.Tag -or $existing.name -ne $State.Title) { throw "A conflicting GitHub Release already exists for '$($State.Tag)'." }
        $bodyView = Get-ProcessResult -FilePath 'gh' -ArgumentList @('release', 'view', $State.Tag, '--repo', $script:RepositorySlug, '--json', 'body') -WorkingDirectory $script:RepoRoot -Environment @{ GH_PROMPT_DISABLED = '1' }
        if ($bodyView.ExitCode -ne 0) { throw "Could not verify the existing GitHub Release body for '$($State.Tag)'." }
        try { $existingBody = (($bodyView.Output -join "`n") | ConvertFrom-Json).body }
        catch { throw "Could not interpret the existing GitHub Release body for '$($State.Tag)'." }
        if (($existingBody -replace "`r`n", "`n").Trim() -ne $expectedBody) { throw "The existing GitHub Release body for '$($State.Tag)' differs from the saved release notes." }
        $State.GithubReleaseCreated = $true
        Update-ReleaseProgress -State $State
        return
    }
    $errorMessage = $view.Output -join ' '
    if ($errorMessage -notmatch '(?i)release not found|HTTP 404|not found') { throw "Could not check GitHub Release state for '$($State.Tag)'. Verify GitHub CLI access and network connectivity." }
    Invoke-RequiredProcess -FilePath 'gh' -ArgumentList @('release', 'create', $State.Tag, '--verify-tag', '--repo', $script:RepositorySlug, '--title', $State.Title, '--notes-file', $notesPath) -WorkingDirectory $script:RepoRoot -Environment @{ GH_PROMPT_DISABLED = '1'; GH_NO_UPDATE_NOTIFIER = '1' } -FailureMessage "GitHub Release creation failed for '$($State.Tag)'." | Out-Host
    $State.GithubReleaseCreated = $true
    Update-ReleaseProgress -State $State
}

function Write-PostPublishStatusProposal {
    param([Parameter(Mandatory)][psobject] $Release, [Parameter(Mandatory)][psobject] $State)
    $proposalPath = Join-Path (Get-ReleaseStateDirectory) "publication-status-update-$($Release.Version).json"
    $proposal = [ordered]@{
        version = $Release.Version
        status = 'Published'
        publishedPackages = @($Release.Packages | ForEach-Object { $_.name })
    }
    [IO.File]::WriteAllText($proposalPath, ($proposal | ConvertTo-Json -Depth 4), [Text.UTF8Encoding]::new($false))
    $State | Add-Member -MemberType NoteProperty -Name DocumentationStatusProposal -Value $proposalPath -Force
    Update-ReleaseProgress -State $State
    return $proposalPath
}
