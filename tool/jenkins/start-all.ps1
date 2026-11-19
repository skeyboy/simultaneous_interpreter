[CmdletBinding()]
param([string]$InstallRoot = 'C:\si-jenkins')
$ErrorActionPreference = 'Stop'
& "$InstallRoot/pipeline/tool/jenkins/start.ps1" -InstallRoot $InstallRoot
$config = Get-Content "$InstallRoot/installation.json" -Raw | ConvertFrom-Json
$ready = $false
for ($attempt=0; $attempt -lt 60; $attempt++) {
    try {
        Invoke-WebRequest "$($config.url)login" -TimeoutSec 5 | Out-Null
        if (Test-Path "$InstallRoot/private/agent-secret.txt") { $ready = $true; break }
    } catch { }
    Start-Sleep -Seconds 3
}
if (-not $ready) { throw 'Controller startup timed out; inspect controller.err.log.' }
& "$InstallRoot/pipeline/tool/jenkins/start-agent.ps1" -InstallRoot $InstallRoot
