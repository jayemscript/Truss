# Generate, compile, serve, and stop modular and standalone apps.
[CmdletBinding()]
param(
    [string] $TrussPath,
    [Parameter(Mandatory)][string] $WorkingDirectory,
    [switch] $UseWorkspaceCli,
    [switch] $UseLocalPackages,
    [string] $WorkspaceRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path,
    [string] $FrameworkPackagesRoot = $WorkspaceRoot,
    [string] $PackageVersion
)

$ErrorActionPreference = 'Stop'
$commonPath = Join-Path $PSScriptRoot 'release/Common.ps1'
. $commonPath
$script:WorkspaceRoot = [IO.Path]::GetFullPath($WorkspaceRoot)
$script:UseWorkspaceCli = [bool]$UseWorkspaceCli
$script:CargoOverrideConfig = $null
$script:OriginalCargoHome = $env:CARGO_HOME
# Keep workspace runs aligned with the installed CLI command.
$script:WorkspaceCliTarget = 'truss-rs'
$root = [IO.Path]::GetFullPath($WorkingDirectory)
if (-not $UseWorkspaceCli -and -not (Test-Path -LiteralPath $TrussPath -PathType Leaf)) { throw "Truss executable not found at '$TrussPath'." }
[void][IO.Directory]::CreateDirectory($root)

if ($UseLocalPackages) {
    $overrideDirectory = Join-Path $root 'cargo-overrides'
    [void][IO.Directory]::CreateDirectory($overrideDirectory)
    $cargoHome = Join-Path $root 'cargo-home'
    [void][IO.Directory]::CreateDirectory($cargoHome)
    $sourceCargoHome = if ($env:CARGO_HOME) { $env:CARGO_HOME } else { Join-Path ([Environment]::GetFolderPath('UserProfile')) '.cargo' }
    foreach ($cacheDirectory in @('registry', 'git')) {
        $sourceCache = Join-Path $sourceCargoHome $cacheDirectory
        if (Test-Path -LiteralPath $sourceCache -PathType Container) {
            Copy-Item -LiteralPath $sourceCache -Destination $cargoHome -Recurse -Force
        }
    }
    $packageNames = @('truss-rs', 'truss-rs-core', 'truss-rs-axum')
    $patchLines = foreach ($packageName in $packageNames) {
        $candidates = @()
        if ($PackageVersion) { $candidates += (Join-Path $FrameworkPackagesRoot "$packageName-$PackageVersion") }
        $candidates += @((Join-Path $FrameworkPackagesRoot $packageName), (Join-Path $FrameworkPackagesRoot "crates/$packageName"))
        $packageDirectory = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -First 1
        if (-not $packageDirectory) { throw "Could not find extracted or workspace package '$packageName' beneath '$FrameworkPackagesRoot'." }
        $packagePath = (Resolve-Path -LiteralPath $packageDirectory).Path.Replace('\', '/').Replace('"', '\"')
        "$packageName = { path = `"$packagePath`" }"
    }
    $configText = "[patch.crates-io]`n$($patchLines -join "`n")`n"
    $script:CargoOverrideConfig = Join-Path $overrideDirectory 'config.toml'
    [IO.File]::WriteAllText($script:CargoOverrideConfig, $configText, [Text.UTF8Encoding]::new($false))
    Copy-Item -LiteralPath $script:CargoOverrideConfig -Destination (Join-Path $cargoHome 'config.toml') -Force
    $env:CARGO_HOME = $cargoHome
}

function Invoke-TrussCommand {
    param([string[]] $Arguments, [string] $CurrentDirectory)
    $startInfo = [Diagnostics.ProcessStartInfo]::new()
    if ($script:UseWorkspaceCli) {
        $startInfo.FileName = 'cargo'
        foreach ($argument in @('run', '--manifest-path', (Join-Path $script:WorkspaceRoot 'Cargo.toml'), '--locked', '--bin', $script:WorkspaceCliTarget, '--')) { [void]$startInfo.ArgumentList.Add($argument) }
    }
    else { $startInfo.FileName = $TrussPath }
    $startInfo.WorkingDirectory = $CurrentDirectory
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    foreach ($argument in $Arguments) { [void]$startInfo.ArgumentList.Add($argument) }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $startInfo
    if (-not $process.Start()) { throw "Could not start '$TrussPath'." }
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    $process.WaitForExit()
    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    if ($process.ExitCode -ne 0) { throw "truss-rs $($Arguments -join ' ') failed with exit code $($process.ExitCode).`n$stdout`n$stderr" }
}

function Get-FreePort {
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $listener.Start()
    try { return ([Net.IPEndPoint]$listener.LocalEndpoint).Port }
    finally { $listener.Stop() }
}

function Send-GracefulInterrupt {
    param([Parameter(Mandatory)][Diagnostics.Process] $Process)
    if ($IsWindows) {
        if (-not ('TrussReleaseConsoleSignal' -as [type])) {
            Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class TrussReleaseConsoleSignal {
    [DllImport("kernel32.dll", SetLastError = true)] public static extern bool FreeConsole();
    [DllImport("kernel32.dll", SetLastError = true)] public static extern bool AttachConsole(uint processId);
    [DllImport("kernel32.dll", SetLastError = true)] public static extern bool GenerateConsoleCtrlEvent(uint eventType, uint processGroupId);
    [DllImport("kernel32.dll", SetLastError = true)] public static extern bool SetConsoleCtrlHandler(IntPtr handler, bool add);
}
'@ | Out-Null
        }
        [void][TrussReleaseConsoleSignal]::FreeConsole()
        if (-not [TrussReleaseConsoleSignal]::AttachConsole([uint32]$Process.Id)) { return $false }
        [void][TrussReleaseConsoleSignal]::SetConsoleCtrlHandler([IntPtr]::Zero, $true)
        # Target the app's process group so the verifier stays alive.
        try { return [TrussReleaseConsoleSignal]::GenerateConsoleCtrlEvent(1, [uint32]$Process.Id) }
        finally {
            Start-Sleep -Milliseconds 500
            [void][TrussReleaseConsoleSignal]::FreeConsole()
            [void][TrussReleaseConsoleSignal]::SetConsoleCtrlHandler([IntPtr]::Zero, $false)
        }
    }
    if (-not ('TrussReleaseUnixSignal' -as [type])) {
        Add-Type -TypeDefinition @'
using System.Runtime.InteropServices;
public static class TrussReleaseUnixSignal {
    [DllImport("libc", SetLastError = true)] public static extern int kill(int processId, int signal);
}
'@ | Out-Null
    }
    return [TrussReleaseUnixSignal]::kill($Process.Id, 2) -eq 0
}

function Invoke-AppEndpointChecks {
    param([string] $AppDirectory, [string] $ProjectName, [string[]] $ExpectedPaths)
    $projectManifest = [IO.File]::ReadAllText((Join-Path $AppDirectory 'Cargo.toml'))
    if ($UseLocalPackages -and ($projectManifest.Contains($script:WorkspaceRoot) -or $projectManifest.Contains($script:WorkspaceRoot.Replace('\', '/')))) {
        throw "Generated project '$ProjectName' contains a repository-relative package override."
    }
    Invoke-RequiredProcess -FilePath 'cargo' -ArgumentList @('build') -WorkingDirectory $AppDirectory -FailureMessage "Generated project '$ProjectName' did not build." | Out-Null
    $port = Get-FreePort
    $stdoutPath = Join-Path $AppDirectory 'release-verification.stdout.log'
    $stderrPath = Join-Path $AppDirectory 'release-verification.stderr.log'
    $savedHost = $env:HOST
    $savedPort = $env:PORT
    $env:HOST = '127.0.0.1'
    $env:PORT = [string]$port
    $server = $null
    try {
        $startParameters = @{ FilePath = 'cargo'; ArgumentList = @('run', '--locked'); WorkingDirectory = $AppDirectory; PassThru = $true; RedirectStandardOutput = $stdoutPath; RedirectStandardError = $stderrPath }
        if ($IsWindows) { $startParameters.WindowStyle = 'Hidden' }
        $server = Start-Process @startParameters
    }
    finally {
        $env:HOST = $savedHost
        $env:PORT = $savedPort
    }
    try {
        $deadline = [DateTime]::UtcNow.AddSeconds(60)
        $ready = $false
        while ([DateTime]::UtcNow -lt $deadline) {
            if ($server.HasExited) {
                $details = @()
                if (Test-Path $stdoutPath) { $details += Get-Content -LiteralPath $stdoutPath -Raw }
                if (Test-Path $stderrPath) { $details += Get-Content -LiteralPath $stderrPath -Raw }
                throw "Generated project '$ProjectName' exited before accepting requests.`n$($details -join "`n")"
            }
            try {
                $null = Invoke-WebRequest -Uri "http://127.0.0.1:$port/health" -TimeoutSec 2
                $ready = $true
                break
            }
            catch { Start-Sleep -Milliseconds 500 }
        }
        if (-not $ready) { throw "Generated project '$ProjectName' did not start within 60 seconds." }
        foreach ($path in $ExpectedPaths) {
            $response = Invoke-WebRequest -Uri "http://127.0.0.1:$port$path" -TimeoutSec 10
            if ([int]$response.StatusCode -ne 200) { throw "GET $path returned HTTP $($response.StatusCode) in '$ProjectName'." }
            if ($path -eq '/health') {
                $health = $response.Content | ConvertFrom-Json
                if ($health.status -ne 'ok') { throw "GET /health returned an unexpected JSON body in '$ProjectName'." }
            }
            if ($path -eq '/messages' -and $response.Content -notmatch '(?i)message') {
                throw "GET /messages returned unexpected content in '$ProjectName'."
            }
        }
    }
    finally {
        if ($server -and -not $server.HasExited) {
            $signalSent = Send-GracefulInterrupt -Process $server
            if (-not $server.WaitForExit(15000)) {
                try { $server.Kill($true) } catch { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
                throw "Generated project '$ProjectName' did not stop after a Ctrl+C shutdown signal."
            }
            if (-not $signalSent) { throw "Could not send a graceful shutdown signal to generated project '$ProjectName'." }
        }
    }
}

function Invoke-TrussNewRun {
    param([string] $ProjectName, [switch] $Standalone)
    $projectPath = Join-Path $root $ProjectName
    if (Test-Path -LiteralPath $projectPath) { throw "Verification destination '$projectPath' already exists." }
    $port = Get-FreePort
    $arguments = @()
    if ($script:UseWorkspaceCli) {
        $arguments += @('run', '--manifest-path', (Join-Path $script:WorkspaceRoot 'Cargo.toml'), '--locked', '--bin', $script:WorkspaceCliTarget, '--')
    }
    $arguments += @('new', $ProjectName)
    if ($Standalone) { $arguments += '--standalone' }
    $arguments += '--run'

    $stdoutPath = Join-Path $root "$ProjectName-run.stdout.log"
    $stderrPath = Join-Path $root "$ProjectName-run.stderr.log"
    $savedHost = $env:HOST
    $savedPort = $env:PORT
    $env:HOST = '127.0.0.1'
    $env:PORT = [string]$port
    $server = $null
    try {
        $filePath = if ($script:UseWorkspaceCli) { 'cargo' } else { $TrussPath }
        $startParameters = @{ FilePath = $filePath; ArgumentList = $arguments; WorkingDirectory = $root; PassThru = $true; RedirectStandardOutput = $stdoutPath; RedirectStandardError = $stderrPath }
        if ($IsWindows) { $startParameters.WindowStyle = 'Hidden' }
        $server = Start-Process @startParameters
    }
    finally {
        $env:HOST = $savedHost
        $env:PORT = $savedPort
    }

    try {
        $deadline = [DateTime]::UtcNow.AddSeconds(90)
        $ready = $false
        while ([DateTime]::UtcNow -lt $deadline) {
            if ($server.HasExited) {
                $details = @()
                if (Test-Path $stdoutPath) { $details += Get-Content -LiteralPath $stdoutPath -Raw }
                if (Test-Path $stderrPath) { $details += Get-Content -LiteralPath $stderrPath -Raw }
                throw "truss-rs new $ProjectName --run exited before serving HTTP.`n$($details -join "`n")"
            }
            try {
                $response = Invoke-WebRequest -Uri "http://127.0.0.1:$port/health" -TimeoutSec 2
                $health = $response.Content | ConvertFrom-Json
                if ([int]$response.StatusCode -ne 200 -or $health.status -ne 'ok') { throw 'Unexpected /health response.' }
                $ready = $true
                break
            }
            catch { Start-Sleep -Milliseconds 500 }
        }
        if (-not $ready) { throw "truss-rs new $ProjectName --run did not serve /health on configured port $port." }
        if ($Standalone -and -not (Test-Path -LiteralPath (Join-Path $projectPath 'src/routes.rs') -PathType Leaf)) {
            throw "Standalone app '$ProjectName' did not generate its Axum route module."
        }
    }
    finally {
        if ($server -and -not $server.HasExited) {
            $signalSent = Send-GracefulInterrupt -Process $server
            if (-not $server.WaitForExit(15000)) {
                try { $server.Kill($true) } catch { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue }
                throw "truss-rs new $ProjectName --run did not exit after a Ctrl+C signal."
            }
            if (-not $signalSent) { throw "Could not send a graceful shutdown signal to truss-rs new $ProjectName --run." }
        }
    }
}

$modularName = 'release-check-app'
$modularPath = Join-Path $root $modularName
if (Test-Path -LiteralPath $modularPath) { throw "Verification destination '$modularPath' already exists." }
Invoke-TrussCommand -Arguments @('new', $modularName) -CurrentDirectory $root
Invoke-TrussCommand -Arguments @('generate', 'module', 'messages') -CurrentDirectory $modularPath
Invoke-AppEndpointChecks -AppDirectory $modularPath -ProjectName $modularName -ExpectedPaths @('/health', '/messages')

Invoke-TrussNewRun -ProjectName 'release-modular-run-check'
Invoke-TrussNewRun -ProjectName 'release-standalone-run-check' -Standalone

Write-Host 'Truss CLI generated and served modular and standalone applications successfully.'
$env:CARGO_HOME = $script:OriginalCargoHome
