$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../release/Common.ps1')
. (Join-Path $PSScriptRoot '../release/Validation.ps1')

$script:GitFacts = @{
    Branch = 'main'
    Status = @()
    Commit = 'commit-123'
    RemoteCommit = 'commit-123'
    LocalTag = $false
    RemoteTag = $false
}
$script:GitCalls = [Collections.Generic.List[string]]::new()
$script:GithubReleaseExists = $false
$script:GithubArguments = @()

function Invoke-GitReadOnly {
    param([string[]] $ArgumentList, [int[]] $AllowedExitCodes = @(0))
    $script:GitCalls.Add($ArgumentList[0])
    switch ($ArgumentList[0]) {
        'branch' { return [pscustomobject]@{ ExitCode = 0; Output = @($script:GitFacts.Branch) } }
        'status' { return [pscustomobject]@{ ExitCode = 0; Output = @($script:GitFacts.Status) } }
        'rev-parse' { return [pscustomobject]@{ ExitCode = 0; Output = @($script:GitFacts.Commit) } }
        'ls-remote' {
            $output = if ($ArgumentList -contains 'refs/heads/main') {
                @("$($script:GitFacts.RemoteCommit) refs/heads/main")
            } elseif ($script:GitFacts.RemoteTag) {
                @("remote-tag refs/tags/v0.2.0")
            } else { @() }
            return [pscustomobject]@{ ExitCode = 0; Output = $output }
        }
        'show-ref' {
            $exitCode = if ($script:GitFacts.LocalTag) { 0 } else { 1 }
            return [pscustomobject]@{ ExitCode = $exitCode; Output = @() }
        }
        default { throw "Unexpected mocked Git operation '$($ArgumentList[0])'." }
    }
}

function Get-ProcessResult {
    param([string] $FilePath, [string[]] $ArgumentList, [string] $WorkingDirectory, [hashtable] $Environment = @{})
    $script:GithubArguments = $ArgumentList
    if ($script:GithubReleaseExists) { return [pscustomobject]@{ ExitCode = 0; Output = @('{"tagName":"v0.2.0"}') } }
    return [pscustomobject]@{ ExitCode = 1; Output = @('release not found') }
}

function Assert-Throws {
    param([scriptblock] $Action, [string] $ExpectedText)
    try { & $Action; throw "Expected an error containing '$ExpectedText'." }
    catch { if ($_.Exception.Message -notlike "*$ExpectedText*") { throw } }
}

$release = [pscustomobject]@{ Tag = 'v0.2.0' }
if ((Assert-LiveRepositoryState) -ne 'commit-123') { throw 'The main branch preflight returned the wrong commit.' }

$script:GitCalls.Clear()
$script:GitFacts.Branch = 'feat/work'
Assert-Throws { Assert-LiveRepositoryState } "only from branch 'main'"
if ($script:GitCalls.Count -ne 1) { throw 'The branch guard ran later Git checks after rejecting a non-main branch.' }

$script:GitCalls.Clear()
$script:GitFacts.Branch = 'main'
$script:GitFacts.Status = @(' M README.md')
Assert-Throws { Assert-LiveRepositoryState } 'clean working tree'

$script:GitFacts.Status = @()
$script:GitFacts.RemoteCommit = 'different-commit'
Assert-Throws { Assert-LiveRepositoryState } 'match origin/main'
$script:GitFacts.RemoteCommit = 'commit-123'

$script:GitCalls.Clear()
Assert-ReleaseTagAndGithubState -Release $release
if ($script:GitCalls[0] -ne 'show-ref') { throw 'The local tag check must run before remote tag checks.' }
if ($script:GithubArguments -notcontains 'tagName,name') { throw 'The GitHub release preflight must request the supported tagName and name JSON fields.' }

$script:GitFacts.LocalTag = $true
$script:GitCalls.Clear()
Assert-Throws { Assert-ReleaseTagAndGithubState -Release $release } 'Local tag'
if ($script:GitCalls.Count -ne 1) { throw 'The local tag conflict did not stop before remote checks.' }
$script:GitFacts.LocalTag = $false

$script:GitFacts.RemoteTag = $true
Assert-Throws { Assert-ReleaseTagAndGithubState -Release $release } 'Remote tag'
$script:GitFacts.RemoteTag = $false

$script:GithubReleaseExists = $true
Assert-Throws { Assert-ReleaseTagAndGithubState -Release $release } 'GitHub Release'

Write-Host 'Mocked release branch, clean-tree, remote, and tag preflight tests passed.'
