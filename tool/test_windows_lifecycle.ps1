[CmdletBinding()]
param([string]$Workspace = 'C:\si')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$executables = @(Get-ChildItem -LiteralPath (Join-Path $root 'apps/desktop/build/windows') -Filter simultaneous_interpreter.exe -Recurse |
    Where-Object { $_.FullName -match '\\runner\\Debug\\' })
if ($executables.Count -ne 1) { throw 'Build one Debug architecture with WINDOW_LIFECYCLE_SMOKE_TEST=true and SKIP_DEV_PAGE=true.' }
$report = Join-Path $root ('apps/desktop/build/lifecycle-smoke-' + [Guid]::NewGuid().ToString('N'))
$app = Start-Process -FilePath $executables[0].FullName -WorkingDirectory $executables[0].DirectoryName -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput "$report.out.log" -RedirectStandardError "$report.err.log"
$processHandle = $app.Handle
if (-not $app.WaitForExit(60000)) {
    Stop-Process -Id $app.Id -ErrorAction SilentlyContinue
    Get-Content -LiteralPath "$report.out.log" -Tail 20 -ErrorAction SilentlyContinue
    throw "Lifecycle test timed out; diagnostics: $report"
}
$output = Get-Content -LiteralPath "$report.out.log" -Raw
Write-Host "Exit code: $($app.ExitCode); diagnostics: $report"
$output -split '\r?\n' | Where-Object { $_ -match 'WINDOW_LIFECYCLE_SMOKE_TEST' } | Write-Output
if ($app.ExitCode -ne 0 -or $output -notmatch 'WINDOW_LIFECYCLE_SMOKE_TEST: passed' -or $output -match 'WINDOW_LIFECYCLE_SMOKE_TEST_FAILED') {
    Get-Content -LiteralPath "$report.err.log" -Tail 20 -ErrorAction SilentlyContinue
    throw 'Closing child engines with pending RPC failed.'
}
