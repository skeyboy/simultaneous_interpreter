[CmdletBinding()]
param([string]$InstallRoot = 'C:\si-jenkins')
$ErrorActionPreference = 'Stop'
$config = Get-Content "$InstallRoot/installation.json" -Raw | ConvertFrom-Json
if (Test-Path "$InstallRoot/agent.pid") {
    $oldId = [int](Get-Content "$InstallRoot/agent.pid")
    $old = Get-CimInstance Win32_Process -Filter "ProcessId=$oldId" -ErrorAction SilentlyContinue
    if ($old -and $old.CommandLine -like "*$InstallRoot/downloads/agent.jar*") { Write-Host 'Jenkins agent already running.'; return }
}
if (-not (Test-Path "$InstallRoot/private/agent-secret.txt")) { throw 'Wait for controller bootstrap to complete.' }
Invoke-WebRequest "$($config.url)jnlpJars/agent.jar" -OutFile "$InstallRoot/downloads/agent.jar"
$process = Start-Process -FilePath $config.java -ArgumentList @('-Dfile.encoding=UTF-8','-Xmx512m','-jar',"`"$InstallRoot/downloads/agent.jar`"",'-url',$config.url,'-name','windows-local','-secret',"`"@$InstallRoot/private/agent-secret.txt`"",'-webSocket','-workDir',"`"$($config.agentRoot)`"") `
    -WorkingDirectory $InstallRoot -WindowStyle Hidden -RedirectStandardOutput "$InstallRoot/agent.out.log" -RedirectStandardError "$InstallRoot/agent.err.log" -PassThru
$process.Id | Set-Content "$InstallRoot/agent.pid"
Write-Host 'Jenkins Windows agent starting.'
