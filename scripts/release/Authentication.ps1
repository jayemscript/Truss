# Load and validate the local crates.io token without prompting.
function Assert-CratesIoCredentialIsPrivate {
    param([Parameter(Mandatory)][string] $Path)
    $relativePath = [IO.Path]::GetRelativePath($script:RepoRoot, $Path).Replace('\', '/')
    $ignoreResult = Invoke-GitReadOnly -ArgumentList @('check-ignore', '--quiet', '--', $relativePath) -AllowedExitCodes @(0, 1, 128)
    if ($ignoreResult.ExitCode -ne 0) {
        throw "Live publishing is blocked because '$relativePath' is not excluded by Git ignore rules. Add it to .gitignore before publishing."
    }
    $trackedResult = Invoke-GitReadOnly -ArgumentList @('ls-files', '--error-unmatch', '--', $relativePath) -AllowedExitCodes @(0, 1, 128)
    if ($trackedResult.ExitCode -eq 0) {
        throw "Live publishing is blocked because '$relativePath' is tracked by Git. Remove the credential file from repository history before continuing."
    }
}

function Get-CratesIoToken {
    param([string] $Path = (Join-Path $script:RepoRoot 'crates-api-key.txt'))
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "Crates.io credential file was not found at '$Path'. Create this local file with one API token. No credential prompt or stored-token fallback is available."
    }

    # Check the ignore and index state before opening a file that contains a secret.
    Assert-CratesIoCredentialIsPrivate -Path $Path
    try {
        $raw = [IO.File]::ReadAllText($Path)
    }
    catch {
        throw "Could not read the crates.io credential file at '$Path'. Check its permissions."
    }

    return ConvertTo-CratesIoToken -RawContent $raw -Path $Path
}

function ConvertTo-CratesIoToken {
    param([Parameter(Mandatory)][AllowEmptyString()][string] $RawContent, [string] $Path = 'crates-api-key.txt')
    $token = $RawContent.Trim()
    if ([string]::IsNullOrWhiteSpace($token)) {
        throw "The crates.io credential file at '$Path' is empty. Put one API token on a single line."
    }
    if ($token -match '[\r\n]' -or $token -match '\s') {
        throw "The crates.io credential file at '$Path' must contain exactly one token on one line."
    }
    if ($token -notmatch '\A[\x21-\x7E]{20,512}\z') {
        throw "The crates.io credential file at '$Path' does not contain a valid single-line token."
    }
    return $token
}

function Invoke-CargoPublish {
    param([Parameter(Mandatory)][string] $PackageName, [Parameter(Mandatory)][string] $Token)
    $arguments = @('publish', '--package', $PackageName, '--registry', 'crates-io', '--locked')
    $result = Get-ProcessResult -FilePath 'cargo' -ArgumentList $arguments -WorkingDirectory $script:RepoRoot -Environment @{ CARGO_REGISTRY_TOKEN = $Token; CARGO_REGISTRY_CREDENTIAL_PROVIDER = 'cargo:token' } -RedactValue $Token
    if ($result.ExitCode -ne 0) {
        $details = ($result.Output | Select-Object -Last 10) -join [Environment]::NewLine
        throw "Cargo failed to publish $PackageName with exit code $($result.ExitCode).`n$details"
    }
    return $result.Output
}
