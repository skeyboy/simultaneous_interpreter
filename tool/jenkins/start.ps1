[CmdletBinding()]
param([string]$InstallRoot = 'C:\si-jenkins')
$ErrorActionPreference = 'Stop'
$config = Get-Content "$InstallRoot/installation.json" -Raw | ConvertFrom-Json
$env:JENKINS_HOME = "$InstallRoot/home"
# A boot task can run Controller as SYSTEM, so the signed-in user may not be
# allowed to inspect its command line. Prefer the actual Jenkins HTTP endpoint.
try {
    $response=Invoke-WebRequest "$($config.url)login" -NoProxy -TimeoutSec 3
    if($response.Headers['X-Jenkins']){Write-Host "Jenkins is already running: $($config.url)";return}
}catch{}
if (Test-Path "$InstallRoot/controller.pid") {
    $oldId = [int](Get-Content "$InstallRoot/controller.pid")
    $old = Get-CimInstance Win32_Process -Filter "ProcessId=$oldId" -ErrorAction SilentlyContinue
    if ($old -and $old.CommandLine -like "*$InstallRoot/downloads/jenkins.war*") { Write-Host "Jenkins is already running: $($config.url)"; return }
}
$listenAddress = if ($config.listenAddress) { $config.listenAddress } else { '127.0.0.1' }
$process = Start-Process -FilePath $config.java -ArgumentList @('-Djenkins.install.runSetupWizard=false','-Dfile.encoding=UTF-8','-Xmx1536m','-jar',"`"$InstallRoot/downloads/jenkins.war`"","--httpListenAddress=$listenAddress","--httpPort=$($config.port)") `
    -WorkingDirectory $InstallRoot -WindowStyle Hidden -RedirectStandardOutput "$InstallRoot/controller.out.log" -RedirectStandardError "$InstallRoot/controller.err.log" -PassThru
$process.Id | Set-Content "$InstallRoot/controller.pid"
Write-Host "Jenkins starting: $($config.url)"
