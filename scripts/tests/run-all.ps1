# Parse release scripts and run the mocked authentication and recovery checks.
$ErrorActionPreference = 'Stop'

$parseErrors = [Collections.Generic.List[string]]::new()
$scripts = Get-ChildItem -LiteralPath (Join-Path $PSScriptRoot '..') -Filter '*.ps1' -Recurse -File
foreach ($file in $scripts) {
    $tokens = $null
    $errors = $null
    [void][Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$tokens, [ref]$errors)
    foreach ($error in $errors) { $parseErrors.Add("$($file.FullName): $($error.Message)") }
}
if ($parseErrors.Count -gt 0) { throw ($parseErrors -join [Environment]::NewLine) }

$pwshPath = (Get-Command 'pwsh' -ErrorAction Stop).Source
foreach ($testName in @('authentication.tests.ps1', 'validation.tests.ps1', 'release.tests.ps1')) {
    $testPath = Join-Path $PSScriptRoot $testName
    & $pwshPath -NoProfile -NonInteractive -File $testPath
    if ($LASTEXITCODE -ne 0) { throw "$testName failed with exit code $LASTEXITCODE." }
}

Write-Host 'PowerShell release script parsing and mocked automation tests passed.'
