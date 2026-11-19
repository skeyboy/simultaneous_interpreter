[CmdletBinding()]
param([string]$InstallRoot='C:\si-jenkins',[string]$Version='7.7.0',[string]$Proxy='')
$ErrorActionPreference='Stop'
if($Version -notmatch '^\d+\.\d+\.\d+$'){throw 'Use a stable PowerShell version.'}
$architecture=if($env:PROCESSOR_ARCHITECTURE -eq 'ARM64'){'arm64'}else{'x64'}
$name="PowerShell-$Version-win-$architecture.zip"
$options=@{};if($Proxy){$options.Proxy=$Proxy}
$release=Invoke-RestMethod "https://api.github.com/repos/PowerShell/PowerShell/releases/tags/v$Version" @options
$archive=@($release.assets|Where-Object name -eq $name)
$hashes=@($release.assets|Where-Object name -eq 'hashes.sha256')
if($archive.Count -ne 1 -or $hashes.Count -ne 1){throw 'Official PowerShell release assets missing.'}
New-Item -ItemType Directory -Force "$InstallRoot/downloads","$InstallRoot/tools"|Out-Null
Invoke-WebRequest $archive[0].browser_download_url -OutFile "$InstallRoot/downloads/$name" @options
Invoke-WebRequest $hashes[0].browser_download_url -OutFile "$InstallRoot/downloads/powershell-hashes.sha256" @options
$manifest=Get-Content "$InstallRoot/downloads/powershell-hashes.sha256" -Raw
$match=[regex]::Match($manifest,'(?im)^([0-9a-f]{64})\s+\*?(?:\./)?'+[regex]::Escape($name)+'\s*$')
if(-not $match.Success -or (Get-FileHash "$InstallRoot/downloads/$name" -Algorithm SHA256).Hash -ne $match.Groups[1].Value){throw 'PowerShell SHA-256 verification failed.'}
$directory="$InstallRoot/tools/powershell-$Version"
if(-not (Test-Path "$directory/pwsh.exe")){Expand-Archive -LiteralPath "$InstallRoot/downloads/$name" -DestinationPath $directory}
[IO.File]::WriteAllText("$InstallRoot/tools/powershell-current.txt","$directory/pwsh.exe")
& "$directory/pwsh.exe" -NoProfile -Command '$PSVersionTable.PSVersion.ToString()'
if($LASTEXITCODE -ne 0){throw 'Standalone PowerShell failed to start.'}
Write-Host "Standalone PowerShell installed: $directory"
