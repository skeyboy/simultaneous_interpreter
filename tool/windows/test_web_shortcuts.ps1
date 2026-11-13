param(
  [string]$WorkspaceRoot = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
  [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
$testRoot = (Resolve-Path -LiteralPath $WorkspaceRoot).Path
$reportPath = Join-Path $testRoot 'web-shortcut-smoke.json'
$stdoutPath = Join-Path $testRoot 'web-shortcut-smoke.out.log'
$stderrPath = Join-Path $testRoot 'web-shortcut-smoke.err.log'
$architecture = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
$demoDirectory = Join-Path $testRoot "apps/desktop/build/windows/$architecture/runner/Debug"
$demoExecutable = Join-Path $demoDirectory 'simultaneous_interpreter.exe'
if (-not $SkipBuild) {
  Push-Location (Join-Path $testRoot 'apps/desktop')
  try {
    & flutter build windows --debug --no-pub --dart-define=SKIP_DEV_PAGE=true --dart-define=WEB_SHORTCUT_SMOKE_TEST=true "--dart-define=WEB_SHORTCUT_SMOKE_REPORT=$reportPath"
    if ($LASTEXITCODE -ne 0) { throw 'Smoke build failed' }
  } finally { Pop-Location }
}
$startedAt = Get-Date
$testProcess = Start-Process -FilePath $demoExecutable -WorkingDirectory $demoDirectory -WindowStyle Hidden -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath -PassThru
if (-not $testProcess.WaitForExit(45000)) {
  Stop-Process -Id $testProcess.Id
  throw "Smoke test timed out. Logs: $stdoutPath"
}
if (-not (Test-Path -LiteralPath $reportPath) -or (Get-Item -LiteralPath $reportPath).LastWriteTime -lt $startedAt) {
  throw "No fresh smoke report. Logs: $stdoutPath"
}
$report = Get-Content -LiteralPath $reportPath -Raw | ConvertFrom-Json
if ($testProcess.ExitCode -ne 0 -or $report.passed -ne $true) {
  throw "Smoke test failed: $(ConvertTo-Json -InputObject $report -Depth 10 -Compress)"
}
$report | ConvertTo-Json -Depth 10
Write-Output "Web shortcut integration passed. Report: $reportPath"
