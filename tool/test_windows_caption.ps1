[CmdletBinding()]
param(
    [string]$Workspace = 'C:\si',
    [string]$FlutterEphemeralDirectory,
    [ValidateSet('arm64', 'x64')]
    [string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' })
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
if (-not $FlutterEphemeralDirectory) {
    $FlutterEphemeralDirectory = Join-Path $root 'apps/desktop/windows/flutter/ephemeral'
}
$flutterRuntime = (Resolve-Path -LiteralPath $FlutterEphemeralDirectory).ProviderPath
if (-not (Test-Path -LiteralPath (Join-Path $flutterRuntime 'flutter_windows.dll.lib'))) {
    throw 'Build Windows once to generate the Flutter runtime and headers.'
}
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$visualStudio = & $vswhere -latest -products '*' -property installationPath
if (-not $visualStudio) { throw 'Visual Studio C++ tools are required.' }
$vcvars = Join-Path $visualStudio 'VC/Auxiliary/Build/vcvarsall.bat'
$target = if ($Architecture -eq 'x64') { 'amd64' } else { 'arm64' }
$testSource = Join-Path $root 'apps/desktop/windows/runner/test/window_caption_test.cpp'
$testDirectory = Join-Path $root 'apps/desktop/build/native-caption-test'
New-Item -ItemType Directory -Force -Path $testDirectory | Out-Null
$command = @"
@echo off
call "$vcvars" $target
if errorlevel 1 exit /b 1
cl /nologo /std:c++17 /EHsc /MDd /DUNICODE /D_UNICODE /DNOMINMAX /I"$flutterRuntime" "$testSource" "$root\apps\desktop\windows\runner\win32_window.cpp" "$root\apps\desktop\windows\runner\window_caption.cpp" "$root\apps\desktop\windows\runner\window_presentation.cpp" "$flutterRuntime\flutter_windows.dll.lib" user32.lib gdi32.lib comctl32.lib advapi32.lib dwmapi.lib /Fe:caption_test.exe
if errorlevel 1 exit /b 1
set "PATH=$flutterRuntime;%PATH%"
caption_test.exe
exit /b %errorlevel%
"@
$commandPath = Join-Path $testDirectory 'run.cmd'
[IO.File]::WriteAllText($commandPath, $command, [Text.Encoding]::Default)
Push-Location $testDirectory
try {
    & $commandPath
    if ($LASTEXITCODE -ne 0) { throw "Native window caption regression failed: $LASTEXITCODE" }
} finally { Pop-Location }
