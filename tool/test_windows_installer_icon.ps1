[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$SourceDir,
    [Parameter(Mandatory = $true)][string]$WebViewBootstrapper,
    [Parameter(Mandatory = $true)][string]$IsccPath,
    [ValidateSet('x64', 'arm64', 'universal')][string]$Architecture = 'arm64',
    [string]$X64SourceDir = '',
    [string]$Arm64SourceDir = ''
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).ProviderPath
$testName = 'PnutsIconTest-' + [Guid]::NewGuid().ToString('N')
$stage = Join-Path $env:TEMP $testName
$install = Join-Path $stage 'app'
New-Item -ItemType Directory -Path $stage | Out-Null
# Exercise the real installer template with an isolated identity and shortcuts.
$template = Get-Content (Join-Path $PSScriptRoot 'windows/installer.iss') -Raw -Encoding UTF8
$template = $template.Replace('B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0', [Guid]::NewGuid().ToString())
$appName = [string][char]0x8BD1 + [char]0x5458 + [char]0x540C + [char]0x4F20
$template = $template.Replace('Simultaneous Interpreter', $testName).Replace('譯員同傳', $testName).Replace($appName, $testName).Replace('Programs\SimultaneousInterpreter', "Programs\$testName")
$template = $template.Replace('#define ProductFolder "SimultaneousInterpreter"', "#define ProductFolder `"$testName`"")
$script = Join-Path $stage 'installer.iss'
[IO.File]::WriteAllText($script, $template, [Text.UTF8Encoding]::new($true))
$shell = New-Object -ComObject WScript.Shell
$desktopLink = Join-Path ([Environment]::GetFolderPath('Desktop')) "$testName.lnk"
$startLink = Join-Path ([Environment]::GetFolderPath('Programs')) "$testName.lnk"
$previousIcon = ''
try {
    foreach ($icon in @('apps/desktop/windows/runner/resources/tray_icon.ico', 'apps/desktop/windows/runner/resources/app_icon.ico')) {
        $iconSource = Join-Path $root $icon
        $hash = (Get-FileHash -LiteralPath $iconSource -Algorithm SHA256).Hash.ToLowerInvariant()
        & $IsccPath /Qp '/DAppVersion=0.1.0' '/DBuildNumber=1' "/DTargetArchitecture=$Architecture" `
            "/DSourceDir=$SourceDir" "/DX64SourceDir=$X64SourceDir" "/DArm64SourceDir=$Arm64SourceDir" "/DOutputDir=$stage" '/DPackageName=icon-test' `
            "/DWebViewBootstrapper=$WebViewBootstrapper" "/DAppIconSource=$iconSource" $script
        if ($LASTEXITCODE -ne 0) { throw 'Test installer compilation failed.' }
        $process = Start-Process -FilePath (Join-Path $stage 'icon-test-setup.exe') -ArgumentList @(
            '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/TASKS=desktopicon',
            "/DIR=`"$install`"", "/LOG=`"$stage/install-$hash.log`""
        ) -WindowStyle Hidden -PassThru
        if (-not $process.WaitForExit(60000)) { throw "Test installation timed out. Logs: $stage" }
        if ($process.ExitCode -ne 0) { throw "Test installation failed: $($process.ExitCode). Logs: $stage" }
        $expected = Join-Path $install "icons/pnuts-mic-$hash.ico"
        if ((Get-FileHash -LiteralPath $expected).Hash.ToLowerInvariant() -ne $hash) { throw 'Installed icon content mismatch.' }
        foreach ($link in @($desktopLink, $startLink)) {
            $shortcut = $shell.CreateShortcut($link)
            if ($shortcut.IconLocation -ne "$expected,0") { throw "Wrong shortcut icon: $($shortcut.IconLocation)" }
            $exePath = 'simultaneous_interpreter.exe'
            if ($Architecture -eq 'universal') {
                $native = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' } else { 'x64' }
                $exePath = "bin/$native/simultaneous_interpreter.exe"
            }
            if ($shortcut.TargetPath -ne (Join-Path $install $exePath)) { throw 'Shortcut target changed.' }
        }
        if ($previousIcon -eq $expected) { throw 'Changed icon reused the previous cache path.' }
        $previousIcon = $expected
        Write-Host "Installed and verified desktop/start-menu icons: $hash"
    }
    Write-Host 'Same-version icon upgrade passed. Test identity and application path were isolated.'
} finally {
    $uninstaller = Join-Path $install 'unins000.exe'
    if (Test-Path -LiteralPath $uninstaller) {
        $process = Start-Process -FilePath $uninstaller -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -WindowStyle Hidden -PassThru
        if (-not $process.WaitForExit(60000) -or $process.ExitCode -ne 0) { Write-Warning "Test cleanup incomplete: $install" }
    }
}
