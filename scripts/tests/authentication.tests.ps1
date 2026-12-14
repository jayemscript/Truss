$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../release/Common.ps1')
. (Join-Path $PSScriptRoot '../release/Authentication.ps1')

# Use synthetic credential text and fake Git responses. The real key file and Git executable are never opened.
$script:CredentialGitMode = 'safe'
function Invoke-GitReadOnly {
    param([string[]] $ArgumentList, [int[]] $AllowedExitCodes = @(0))
    if ($ArgumentList[0] -eq 'check-ignore') {
        $code = if ($script:CredentialGitMode -eq 'not-ignored') { 1 } else { 0 }
    }
    else {
        $code = if ($script:CredentialGitMode -eq 'tracked') { 0 } else { 1 }
    }
    return [pscustomobject]@{ ExitCode = $code; Output = @() }
}

function Assert-Throws {
    param([scriptblock] $Action, [string] $ExpectedText)
    try { & $Action; throw "Expected an error containing '$ExpectedText'." }
    catch {
        if ($_.Exception.Message -notlike "*$ExpectedText*") { throw }
    }
}

$synthetic = 'synthetic-token-1234567890-abcdefghijklmnopqrstuvwxyz'
$parsed = ConvertTo-CratesIoToken -RawContent "  $synthetic`r`n" -Path 'synthetic-token-file.txt'
if ($parsed -cne $synthetic) { throw 'Credential trimming did not preserve the synthetic token.' }

Assert-Throws { ConvertTo-CratesIoToken -RawContent '' } 'empty'
Assert-Throws { ConvertTo-CratesIoToken -RawContent "$synthetic`nsecond-token-1234567890" } 'one token'
Assert-Throws { ConvertTo-CratesIoToken -RawContent 'short' } 'valid single-line token'
Assert-Throws { ConvertTo-CratesIoToken -RawContent "synthetic token with spaces 1234567890" } 'one token'

$credentialRoot = Join-Path ([IO.Path]::GetTempPath()) ("truss-credential-test-" + [guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($credentialRoot)
$credentialPath = Join-Path $credentialRoot 'synthetic-token-file.txt'
$oldAmbientToken = $env:CARGO_REGISTRY_TOKEN
try {
    [IO.File]::WriteAllText($credentialPath, "  $synthetic`r`n")
    if ((Get-CratesIoToken -Path $credentialPath) -cne $synthetic) { throw 'Credential file loading failed.' }
    $script:CredentialGitMode = 'not-ignored'
    Assert-Throws { Get-CratesIoToken -Path $credentialPath } 'not excluded'
    $script:CredentialGitMode = 'tracked'
    Assert-Throws { Get-CratesIoToken -Path $credentialPath } 'tracked by Git'
    $script:CredentialGitMode = 'safe'
    $env:CARGO_REGISTRY_TOKEN = 'ambient-token-must-not-be-used-123456789'
    Assert-Throws { Get-CratesIoToken -Path (Join-Path $credentialRoot 'missing.txt') } 'was not found'
}
finally {
    $env:CARGO_REGISTRY_TOKEN = $oldAmbientToken
    Remove-Item -LiteralPath $credentialRoot -Recurse -Force
}

$result = Get-ProcessResult -FilePath 'pwsh' -ArgumentList @('-NoProfile', '-Command', '[Console]::WriteLine([Environment]::GetEnvironmentVariable(''CARGO_REGISTRY_TOKEN''))') -WorkingDirectory $script:RepoRoot -Environment @{ CARGO_REGISTRY_TOKEN = $synthetic } -RedactValue $synthetic
if (($result.Output -join '') -ne '[redacted]') { throw 'Child process output was not redacted.' }
if ([Environment]::GetEnvironmentVariable('CARGO_REGISTRY_TOKEN', 'Process') -eq $synthetic) { throw 'Synthetic token environment was not restored after the child process.' }

Write-Host 'Synthetic crates.io credential parsing and child-process redaction tests passed.'
