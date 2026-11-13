[CmdletBinding()]
param(
    [switch]$Permission,
    [string]$Workspace = 'C:\si',
    [ValidateSet('arm64', 'x64')]
    [string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' })
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$ephemeral = Join-Path $root 'apps/desktop/windows/flutter/ephemeral'
$packages = Join-Path $root "apps/desktop/build/windows/$Architecture/packages"
$includes = @(
    $ephemeral,
    (Join-Path $ephemeral 'cpp_client_wrapper/include'),
    (Join-Path $packages 'Microsoft.Web.WebView2/build/native/include'),
    (Join-Path $packages 'Microsoft.Windows.ImplementationLibrary/include')
)
foreach ($include in $includes) {
    if (-not (Test-Path -LiteralPath $include)) {
        throw "Build the Windows app first; required include directory is missing: $include"
    }
}
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$visualStudio = & $vswhere -latest -products '*' -property installationPath
if (-not $visualStudio) { throw 'Visual Studio C++ tools are required.' }
$vcvars = Join-Path $visualStudio 'VC/Auxiliary/Build/vcvarsall.bat'
$target = if ($Architecture -eq 'x64') { 'amd64' } else { 'arm64' }
$testSource = Join-Path $root 'third_party/flutter_inappwebview_windows/windows/test/call_js_handler_callback_test.cpp'
if ($Permission) {
    $testSource = Join-Path $root 'third_party/flutter_inappwebview_windows/windows/test/permission_callback_test.cpp'
}
$permissionSource = Join-Path $root 'third_party/flutter_inappwebview_windows/windows/types/permission_response.cpp'
$testDirectory = Join-Path $root 'apps/desktop/build/native-callback-test'
New-Item -ItemType Directory -Force -Path $testDirectory | Out-Null
$includeArguments = ($includes | ForEach-Object { '/I"' + $_ + '"' }) -join ' '
$command = @"
@echo off
call "$vcvars" $target
if errorlevel 1 exit /b 1
cl /nologo /std:c++20 /EHsc /MDd /DUNICODE /D_UNICODE /DNOMINMAX $includeArguments "$testSource" "$permissionSource" /Fe:callback_test.exe
if errorlevel 1 exit /b 1
callback_test.exe
if errorlevel 1 exit /b 1
cl /nologo /std:c++20 /EHsc /MDd /DUNICODE /D_UNICODE /DNOMINMAX $includeArguments "$root\third_party\flutter_inappwebview_windows\windows\test\cxx20_compatibility_test.cpp" windowsapp.lib /Fe:cxx20_compatibility_test.exe
if errorlevel 1 exit /b 1
cxx20_compatibility_test.exe
exit /b %errorlevel%
"@
$commandPath = Join-Path $testDirectory 'run.cmd'
[IO.File]::WriteAllText($commandPath, $command, [Text.Encoding]::Default)
Push-Location $testDirectory
try {
    & $commandPath
    if ($LASTEXITCODE -ne 0) { throw "Native WebView callback regression failed: $LASTEXITCODE" }
} finally { Pop-Location }
