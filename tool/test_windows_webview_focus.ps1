[CmdletBinding()]
param(
    [string]$Workspace = 'C:\si',
    [string]$DependencyWorkspace = $Workspace,
    [ValidateSet('arm64', 'x64')]
    [string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' })
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$package = Join-Path $DependencyWorkspace "apps/desktop/build/windows/$Architecture/packages/Microsoft.Web.WebView2/build/native"
if (-not (Test-Path -LiteralPath "$package/include/WebView2.h")) { throw 'Build Windows once to restore WebView2 SDK.' }
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$visualStudio = & $vswhere -latest -products '*' -property installationPath
if (-not $visualStudio) { throw 'Visual Studio C++ tools are required.' }
$vcvars = Join-Path $visualStudio 'VC/Auxiliary/Build/vcvarsall.bat'
$target = if ($Architecture -eq 'x64') { 'amd64' } else { 'arm64' }
$testDirectory = Join-Path $root "apps/desktop/build/native-webview-focus-test-$Architecture"
New-Item -ItemType Directory -Force -Path $testDirectory | Out-Null
$dragSource = Get-Content -LiteralPath (Join-Path $root 'modules/webview/lib/src/window_drag_script.dart') -Raw
$menuSource = Get-Content -LiteralPath (Join-Path $root 'modules/webview/lib/src/web_context_menu.dart') -Raw
$dragScript = [regex]::Match($dragSource, "const windowDragScript = r'''([\s\S]*?)''';").Groups[1].Value
$menuScript = [regex]::Match($menuSource, "const suppressPageContextMenuScript = r'''([\s\S]*?)''';").Groups[1].Value
if (-not $dragScript -or -not $menuScript) { throw 'Cannot extract production interaction scripts.' }
$scriptPath = Join-Path $testDirectory 'interaction-scripts.js'
[IO.File]::WriteAllText($scriptPath, $dragScript + "`n" + $menuScript, [Text.UTF8Encoding]::new($false))
$command = @"
@echo off
call "$vcvars" $target
if errorlevel 1 exit /b 1
cl /nologo /std:c++17 /EHsc /MDd /DUNICODE /D_UNICODE /DNOMINMAX /I"$package/include" "$root/third_party/flutter_inappwebview_windows/windows/test/webview_host_focus_test.cpp" "$package/$Architecture/WebView2LoaderStatic.lib" user32.lib advapi32.lib ole32.lib oleaut32.lib version.lib shlwapi.lib /Fe:webview_focus_test.exe
if errorlevel 1 exit /b 1
webview_focus_test.exe legacy
if errorlevel 1 exit /b 1
webview_focus_test.exe
if errorlevel 1 exit /b 1
webview_focus_test.exe scripts "$scriptPath"
exit /b %errorlevel%
"@
$commandPath = Join-Path $testDirectory 'run.cmd'
[IO.File]::WriteAllText($commandPath, $command, [Text.Encoding]::Default)
Push-Location $testDirectory
try {
    & $commandPath
    if ($LASTEXITCODE -ne 0) { throw "WebView2 focus regression failed: $LASTEXITCODE" }
} finally { Pop-Location }
