[CmdletBinding()]
param([string]$InstallDirectory = (Join-Path $env:LOCALAPPDATA 'Programs/SimultaneousInterpreter'))
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).ProviderPath
$installedRoot = (Resolve-Path -LiteralPath $InstallDirectory).ProviderPath.TrimEnd('\')
$source = Join-Path $root 'apps/desktop/windows/runner/resources/app_icon.ico'
$hash = (Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash.ToLowerInvariant()
$iconDir = Join-Path $installedRoot 'icons'
$icon = Join-Path $iconDir "pnuts-mic-$hash.ico"
$backup = Join-Path $root ('build/shortcut-icon-backup/' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $iconDir, $backup | Out-Null
Copy-Item -LiteralPath $source -Destination $icon -Force
if (-not ('Pnuts.ShortcutIconNotification' -as [type])) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
namespace Pnuts {
    public static class ShortcutIconNotification {
        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        public static extern void SHChangeNotify(uint action, uint flags, string item, IntPtr unused);
    }
}
'@
}
$shell = New-Object -ComObject WScript.Shell
$targets = @('simultaneous_interpreter.exe', 'bin/arm64/simultaneous_interpreter.exe', 'bin/x64/simultaneous_interpreter.exe') |
    ForEach-Object { Join-Path $installedRoot $_ }
$updated = 0
foreach ($folder in @([Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('Programs'))) {
    foreach ($link in (Get-ChildItem -LiteralPath $folder -Filter '*.lnk' -Recurse -File)) {
        $shortcut = $shell.CreateShortcut($link.FullName)
        if ($shortcut.TargetPath -notin $targets) { continue }
        Copy-Item -LiteralPath $link.FullName -Destination (Join-Path $backup "$updated.lnk")
        $shortcut.IconLocation = "$icon,0"
        $shortcut.Save()
        [Pnuts.ShortcutIconNotification]::SHChangeNotify(0x2000, 0x5, $link.FullName, [IntPtr]::Zero)
        if ($shell.CreateShortcut($link.FullName).IconLocation -ne "$icon,0") { throw 'Shortcut icon was not saved.' }
        $updated++
        Write-Host "Updated: $($link.FullName)"
    }
}
Write-Host "Updated $updated shortcuts; backups: $backup"
Write-Host "Icon: $icon"
