[CmdletBinding()]
param([string]$Workspace = 'C:\si', [ValidateRange(1,9)][int]$MinimumWindows = 1, [switch]$VerifyWindowBridge, [ValidateRange(0,9)][int]$ExpectedBridgeWindows = 0, [switch]$VerifyLogWindow, [switch]$VerifyHandlers)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$runner = Join-Path $root 'apps/desktop/build/windows'
$executables = @(Get-ChildItem -LiteralPath $runner -Filter simultaneous_interpreter.exe -Recurse |
    Where-Object { $_.FullName -match '\\runner\\Debug\\' })
if ($executables.Count -ne 1) { throw 'Build one Windows Debug architecture first.' }
$exe = $executables[0].FullName
$report = Join-Path $root ('apps/desktop/build/tray-smoke-' + [Guid]::NewGuid().ToString('N') + '.json')
$app = Start-Process -FilePath $exe -ArgumentList "--tray-smoke-report=`"$report`" --tray-smoke-windows=$MinimumWindows" `
    -WorkingDirectory (Split-Path $exe) -WindowStyle Hidden -PassThru `
    -RedirectStandardOutput "$report.out.log" -RedirectStandardError "$report.err.log"
$processHandle = $app.Handle # Cache the native handle before the child exits.
if (-not $app.WaitForExit(30000)) {
    Stop-Process -Id $app.Id -ErrorAction SilentlyContinue
    Write-Host "Timeout diagnostics: $report.out.log and $report.err.log"
    if (Test-Path -LiteralPath $report) { Get-Content -LiteralPath $report }
    Get-Content -LiteralPath "$report.err.log" -Tail 15 -ErrorAction SilentlyContinue
    throw 'Tray smoke process did not exit in 30 seconds.'
}
$processExit = $app.ExitCode
if (-not (Test-Path -LiteralPath $report)) {
    Get-Content -LiteralPath "$report.err.log" -ErrorAction SilentlyContinue
    Get-Content -LiteralPath "$report.out.log" -ErrorAction SilentlyContinue
    throw "Process exited before the background/restore checks finished (exit $processExit)."
}
$result = Get-Content -LiteralPath $report -Raw | ConvertFrom-Json
$result | ConvertTo-Json
Write-Host "Process exit: $processExit; report: $report"
if (-not $result.passed -or $processExit -ne 0) { throw 'Tray integration failed.' }
if ((Get-Content -LiteralPath "$report.out.log" -Raw) -notmatch 'TRAY_CLOSE_CONFIRMATION_SMOKE_TEST: passed') {
    throw 'The main-window confirmation path was not exercised.'
}


if ($VerifyWindowBridge) {
    $lines = @(Get-Content -LiteralPath "$report.out.log" | Where-Object { $_ -match 'WINDOW_SMOKE_TEST' })
    $expected = if ($ExpectedBridgeWindows -gt 0) { $ExpectedBridgeWindows } else { $MinimumWindows }
    if ($lines.Count -lt $expected -or @($lines | Where-Object { $_ -notmatch 'passed: true' }).Count -gt 0) {
        $lines | Write-Output
        throw 'Native/JS window option and data verification did not pass in every window.'
    }
    Write-Host 'JS window creation, initial options and JSON data round trip passed.'
}

if ($VerifyLogWindow) {
    $output = Get-Content -LiteralPath "$report.out.log" -Raw
    if ($output -notmatch 'LOG_SMOKE_TEST_MAIN: passed' -or $output -notmatch 'LOG_SMOKE_TEST_VIEWER: passed') {
        throw 'Log window singleton/history verification failed.'
    }
    Write-Host 'Native log broker, cross-window history and singleton viewer passed.'
}
if ($VerifyHandlers) {
    $lines = @(Get-Content -LiteralPath "$report.out.log" | Where-Object { $_ -match 'HANDLER_SMOKE_TEST' })
    $expected = if ($ExpectedBridgeWindows -gt 0) { $ExpectedBridgeWindows } else { 1 }
    if ($lines.Count -lt $expected -or @($lines | Where-Object { $_ -notmatch 'passed: true' }).Count -gt 0) {
        $lines | Write-Output
        throw 'Multi-handler native/JS verification failed.'
    }
    Write-Host 'Multiple addJavaScriptHandler namespaces, native callbacks, dynamic registration and events passed.'
}
