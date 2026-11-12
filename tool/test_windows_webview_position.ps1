[CmdletBinding()]
param(
    [string]$Workspace = 'C:\si',
    [ValidateSet('arm64', 'x64')]
    [string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' })
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$visualStudio = & $vswhere -latest -products '*' -property installationPath
if (-not $visualStudio) { throw 'Visual Studio C++ tools are required.' }
$vcvars = Join-Path $visualStudio 'VC/Auxiliary/Build/vcvarsall.bat'
$target = if ($Architecture -eq 'x64') { 'amd64' } else { 'arm64' }
$testSource = Join-Path $root 'third_party/flutter_inappwebview_windows/windows/test/webview_host_position_test.cpp'
$testDirectory = Join-Path $root 'apps/desktop/build/native-position-test'
New-Item -ItemType Directory -Force -Path $testDirectory | Out-Null
$command = @"
@echo off
call "$vcvars" $target
if errorlevel 1 exit /b 1
cl /nologo /std:c++17 /EHsc /MDd /DUNICODE /D_UNICODE /DNOMINMAX "$testSource" user32.lib /Fe:position_test.exe
if errorlevel 1 exit /b 1
position_test.exe
exit /b %errorlevel%
"@
$commandPath = Join-Path $testDirectory 'run.cmd'
[IO.File]::WriteAllText($commandPath, $command, [Text.Encoding]::Default)
Push-Location $testDirectory
try {
    & $commandPath
    if ($LASTEXITCODE -ne 0) { throw "Native WebView position regression failed: $LASTEXITCODE" }
} finally { Pop-Location }
