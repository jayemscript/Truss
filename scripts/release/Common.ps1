# Shared process, release-state, and output helpers.
Set-StrictMode -Version Latest

$script:ReleaseModuleRoot = Split-Path -Parent $PSCommandPath
$script:RepoRoot = (Resolve-Path (Join-Path $script:ReleaseModuleRoot '..\..')).Path
$script:OfficialPackages = @('truss-rs-core', 'truss-rs-axum', 'truss-rs', 'truss-rs-cli')
$script:RepositorySlug = 'jayemscript/Truss'

function Write-ReleaseSection {
    param([Parameter(Mandatory)][string] $Title)
    Write-Host "`n$Title"
}

function Write-ReleaseStatus {
    param(
        [Parameter(Mandatory)][string] $Message,
        [ValidateSet('OK', 'INFO', 'WARN')][string] $Kind = 'OK'
    )
    $symbol = switch ($Kind) { 'OK' { '✓' } 'WARN' { '!' } default { '•' } }
    Write-Host "  $symbol $Message"
}

function Get-ReleaseStateDirectory {
    $basePath = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { [Environment]::GetFolderPath('LocalApplicationData') }
    if ([string]::IsNullOrWhiteSpace($basePath)) {
        throw 'Could not locate the local application data directory for release recovery state.'
    }
    $repoHash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($script:RepoRoot))).ToLowerInvariant().Substring(0, 16)
    $directory = Join-Path $basePath (Join-Path 'Truss\releases' $repoHash)
    [void][IO.Directory]::CreateDirectory($directory)
    return $directory
}

function Get-ReleaseStatePath {
    param([Parameter(Mandatory)][string] $Version)
    $safeVersion = $Version -replace '[^0-9A-Za-z.+-]', '_'
    return Join-Path (Get-ReleaseStateDirectory) "$safeVersion.json"
}

function Save-ReleaseState {
    param([Parameter(Mandatory)][psobject] $State)
    $path = Get-ReleaseStatePath -Version $State.Version
    $json = $State | ConvertTo-Json -Depth 8
    [IO.File]::WriteAllText($path, $json, [Text.UTF8Encoding]::new($false))
}

function Read-ReleaseState {
    param([Parameter(Mandatory)][string] $Version)
    $path = Get-ReleaseStatePath -Version $Version
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "No saved release progress exists for version $Version. Start with cargo-crates-publish."
    }
    try {
        return Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
    }
    catch {
        throw "Saved release progress for $Version is unreadable. The state file was left untouched at '$path'."
    }
}

function Get-ProcessResult {
    param(
        [Parameter(Mandatory)][string] $FilePath,
        [Parameter(Mandatory)][string[]] $ArgumentList,
        [Parameter(Mandatory)][string] $WorkingDirectory,
        [hashtable] $Environment = @{},
        [string] $RedactValue
    )

    # Keep the API key out of process arguments and restore the caller's environment after Cargo exits.
    $savedEnvironment = @{}
    foreach ($key in $Environment.Keys) {
        $savedEnvironment[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
        [Environment]::SetEnvironmentVariable($key, [string]$Environment[$key], 'Process')
    }
    try {
        Push-Location -LiteralPath $WorkingDirectory
        try {
            $outputLines = @(& $FilePath @ArgumentList 2>&1 | ForEach-Object { [string]$_ })
            $exitCode = $LASTEXITCODE
        }
        finally {
            Pop-Location
        }
    }
    catch {
        throw "Could not start required tool '$FilePath'. Verify that it is installed and on PATH."
    }
    finally {
        foreach ($key in $Environment.Keys) {
            [Environment]::SetEnvironmentVariable($key, $savedEnvironment[$key], 'Process')
        }
    }

    if ($RedactValue) {
        $outputLines = @($outputLines | ForEach-Object { $_.Replace($RedactValue, '[redacted]') })
    }
    return [pscustomobject]@{ ExitCode = $exitCode; Output = $outputLines }
}

function Invoke-RequiredProcess {
    param(
        [Parameter(Mandatory)][string] $FilePath,
        [Parameter(Mandatory)][string[]] $ArgumentList,
        [Parameter(Mandatory)][string] $WorkingDirectory,
        [string] $FailureMessage,
        [hashtable] $Environment = @{},
        [string] $RedactValue
    )
    $result = Get-ProcessResult -FilePath $FilePath -ArgumentList $ArgumentList -WorkingDirectory $WorkingDirectory -Environment $Environment -RedactValue $RedactValue
    if ($result.ExitCode -ne 0) {
        $summary = ($result.Output | Select-Object -Last 8) -join [Environment]::NewLine
        if ($FailureMessage) {
            if ($summary) { throw "$FailureMessage`n$summary" }
            throw $FailureMessage
        }
        if ($summary) { throw "$FilePath failed with exit code $($result.ExitCode).`n$summary" }
        throw "$FilePath failed with exit code $($result.ExitCode)."
    }
    return $result.Output
}

function Invoke-GitReadOnly {
    param([Parameter(Mandatory)][string[]] $ArgumentList, [int[]] $AllowedExitCodes = @(0))
    $result = Get-ProcessResult -FilePath 'git' -ArgumentList $ArgumentList -WorkingDirectory $script:RepoRoot -Environment @{ GIT_TERMINAL_PROMPT = '0'; GIT_SSH_COMMAND = 'ssh -o BatchMode=yes'; GCM_INTERACTIVE = 'never' }
    if ($result.ExitCode -notin $AllowedExitCodes) {
        $summary = ($result.Output | Select-Object -Last 5) -join ' '
        throw "Git $($ArgumentList[0]) failed with exit code $($result.ExitCode). $summary"
    }
    return $result
}

function Assert-RequiredTools {
    param([Parameter(Mandatory)][string[]] $Names)
    foreach ($name in $Names) {
        if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
            throw "Required tool '$name' is not installed or is not on PATH."
        }
    }
}
