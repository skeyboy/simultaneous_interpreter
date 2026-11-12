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
$testSource = Join-Path $root 'apps/desktop/windows/runner/test/window_presentation_test.cpp'
$testDirectory = Join-Path $root 'apps/desktop/build/native-presentation-test'
New-Item -ItemType Directory -Force -Path $testDirectory | Out-Null
$command = @"
@echo off
call "$vcvars" $target
if errorlevel 1 exit /b 1
pushd "$testDirectory"
if errorlevel 1 exit /b 1
cl /nologo /std:c++17 /EHsc /MDd /DUNICODE /D_UNICODE /DNOMINMAX "$testSource" "$root\apps\desktop\windows\runner\window_presentation.cpp" user32.lib /Fe:presentation_test.exe
if errorlevel 1 exit /b 1
presentation_test.exe
exit /b %errorlevel%
"@
$commandPath = Join-Path $testDirectory 'run.cmd'
[IO.File]::WriteAllText($commandPath, $command, [Text.Encoding]::Default)
# cmd.exe cannot start with a UNC working directory; the batch maps the test
# directory using pushd before compiling either local or shared source paths.
Push-Location $env:TEMP
try {
    & $commandPath
    if ($LASTEXITCODE -ne 0) { throw "Native window presentation regression failed: $LASTEXITCODE" }
} finally { Pop-Location }
