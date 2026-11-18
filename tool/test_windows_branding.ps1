[CmdletBinding()]
param([string]$IsccPath = 'C:/Program Files/Inno Setup 7/ISCC.exe', [switch]$NativeOnly)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$stage = Join-Path $env:TEMP ('si-branding-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $stage | Out-Null
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$vs = & $vswhere -latest -products '*' -property installationPath
if (-not $vs) { throw 'Visual Studio C++ tools are required.' }
$vcvars = Join-Path $vs 'VC/Auxiliary/Build/vcvarsall.bat'
$target = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'amd64' }
foreach ($mode in @('release', 'debug', 'packaged-debug')) {
    $define = switch ($mode) {
        'debug' { '/D_DEBUG /DSI_DEBUG_BUILD' }
        'packaged-debug' { '/DNDEBUG /DSI_DEBUG_BUILD /U_DEBUG' }
        default { '/DNDEBUG' }
    }
    $runtime = if ($mode -eq 'debug') { '/MDd' } else { '/MD' }
    $batch = @"
@echo off
call "$vcvars" $target
if errorlevel 1 exit /b 1
pushd "$stage"
rc /nologo $define /fo brand.res "$root\apps\desktop\windows\runner\Runner.rc"
if errorlevel 1 exit /b 1
cl /nologo /utf-8 /std:c++17 /EHsc $runtime /DUNICODE /D_UNICODE $define "$root\apps\desktop\windows\runner\test\app_branding_test.cpp" brand.res version.lib user32.lib /Fe:brand.exe
if errorlevel 1 exit /b 1
brand.exe
exit /b %errorlevel%
"@
    $batchPath = Join-Path $stage 'native.cmd'
    [IO.File]::WriteAllText($batchPath, $batch, [Text.Encoding]::Default)
    & $batchPath
    if ($LASTEXITCODE -ne 0) { throw "Native branding test failed ($mode)." }
}

if ($NativeOnly) { return }

# All shortcuts and payloads stay inside the fixture. Only a random uninstall
# entry is registered, and it is removed by the fixture uninstaller.
$source = Join-Path $stage 'source'
New-Item -ItemType Directory -Path $source | Out-Null
[IO.File]::WriteAllText((Join-Path $source 'simultaneous_interpreter.exe'), 'fixture')
[IO.File]::WriteAllText((Join-Path $stage 'webview.exe'), 'fixture')
$appId = [Guid]::NewGuid().ToString()
$install = Join-Path $stage 'installed'
$template = [IO.File]::ReadAllText((Join-Path $root 'tool/windows/installer.iss'))
$template = $template.Replace('B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0', $appId).Replace('50F8771A-88BB-4DCD-957F-7BDA23FB7214', $appId)
$template = $template.Replace('{autodesktop}', '{app}\desktop').Replace('{autoprograms}', '{app}\programs')
$template = $template.Replace("  if not HasWebView2 then begin", "  if False then begin")
$shell = New-Object -ComObject WScript.Shell
try {
    foreach ($mode in @('release', 'debug')) {
        foreach ($language in @(0x0804, 0x0404, 0x0c04, 0x1404, 0x1004, 0x0409, 0x0419)) {
            $name = switch ($language) {
                0x0804 { '译员同传' }
                0x1004 { '译员同传' }
                { $_ -in 0x0404, 0x0c04, 0x1404 } { '譯員同傳' }
                default { 'Simultaneous Interpreter' }
            }
            $suffix = if ($mode -eq 'debug') { ' Debug' } else { '' }
            $name += $suffix
            $foreignName = @('译员同传', '譯員同傳', 'Simultaneous Interpreter') | Where-Object { "$_$suffix" -ne $name } | Select-Object -First 1
            $script = Join-Path $stage 'installer.iss'
            [IO.File]::WriteAllText($script, $template.Replace('Language := GetUILanguage;', "Language := $language;"), [Text.UTF8Encoding]::new($true))
            & $IsccPath /Qp '/DTargetArchitecture=x64' '/DAppVersion=0.1.0' '/DBuildNumber=1' "/DBuildMode=$mode" "/DSourceDir=$source" "/DOutputDir=$stage/out" '/DPackageName=brand' "/DWebViewBootstrapper=$stage/webview.exe" "/DAppIconSource=$root/apps/desktop/windows/runner/resources/app_icon.ico" '/DCompressionMethod=none' $script
            if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed.' }
            # Seed old names for this installation plus an unrelated shortcut.
            foreach ($directory in @('desktop', 'programs')) {
                $folder = Join-Path $install $directory
                New-Item -ItemType Directory -Force -Path $folder | Out-Null
                foreach ($oldName in @('译员同传', '譯員同傳', 'Simultaneous Interpreter')) {
                    $link = $shell.CreateShortcut((Join-Path $folder "$oldName$suffix.lnk"))
                    $link.TargetPath = if ($oldName -eq $foreignName) { Join-Path $stage 'other.exe' } else { Join-Path $install 'simultaneous_interpreter.exe' }
                    $link.Save()
                }
                $link = $shell.CreateShortcut((Join-Path $folder 'unrelated.lnk'))
                $link.TargetPath = Join-Path $stage 'other.exe'
                $link.Save()
            }
            $process = Start-Process -FilePath (Join-Path $stage 'out/brand-setup.exe') -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/TASKS=desktopicon', '/APPUPDATE=1', "/DIR=`"$install`"") -WindowStyle Hidden -PassThru
            if (-not $process.WaitForExit(60000) -or $process.ExitCode -ne 0) { throw 'Fixture installation failed.' }
            $entry = Get-ItemProperty "HKCU:/Software/Microsoft/Windows/CurrentVersion/Uninstall/{$appId}_is1"
            if ($entry.DisplayName -ne "$name 0.1.0 ($mode)") { throw "Wrong installed name: $($entry.DisplayName)" }
            foreach ($directory in @('desktop', 'programs')) {
                $folder = Join-Path $install $directory
                foreach ($oldName in @('译员同传', '譯員同傳', 'Simultaneous Interpreter')) {
                    $path = Join-Path $folder "$oldName$suffix.lnk"
                    $shouldExist = ("$oldName$suffix" -eq $name) -or ($oldName -eq $foreignName)
                    if ((Test-Path -LiteralPath $path) -ne $shouldExist) { throw "Shortcut migration failed: $path" }
                }
                if (-not (Test-Path -LiteralPath (Join-Path $folder 'unrelated.lnk'))) { throw 'Unrelated shortcut removed.' }
            }
            Write-Output "Installer language $language ($mode): $name passed."
        }
    }
} finally {
    $uninstaller = Join-Path $install 'unins000.exe'
    if (Test-Path -LiteralPath $uninstaller) {
        $process = Start-Process -FilePath $uninstaller -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -WindowStyle Hidden -PassThru
        if (-not $process.WaitForExit(60000) -or $process.ExitCode -ne 0) { throw "Fixture uninstall failed: $stage" }
    }
}
Write-Output "Branding checks passed. Fixtures: $stage"
