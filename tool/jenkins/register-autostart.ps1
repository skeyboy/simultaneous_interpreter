[CmdletBinding()]
param(
    [string]$InstallRoot='C:\si-jenkins',
    [Parameter(Mandatory=$true)][string]$AgentUser
)
$ErrorActionPreference='Stop'
$resultFile="$InstallRoot/autostart-install-result.json"
try{
    $principal=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
    if(-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Administrator PowerShell is required to register the startup task and firewall rule.'}
    $config=Get-Content "$InstallRoot/installation.json" -Raw|ConvertFrom-Json
    $pwsh=$config.environment.SI_PWSH
    $supervisor="$InstallRoot/pipeline/tool/jenkins/supervise.ps1"
    if(-not (Test-Path $pwsh) -or -not (Test-Path $supervisor)){throw 'Standalone runtime or supervisor is missing.'}
    $settings=New-ScheduledTaskSettingsSet -MultipleInstances IgnoreNew -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 999 -RestartInterval ([TimeSpan]::FromMinutes(1))
    # Controller is independent of an interactive Windows session. The agent
    # keeps the user's GUI, SDKs and Git credential-helper context at logon.
    $action=New-ScheduledTaskAction -Execute $pwsh -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$supervisor`" -Role controller -InstallRoot `"$InstallRoot`"" -WorkingDirectory $InstallRoot
    $trigger=New-ScheduledTaskTrigger -AtStartup
    $trigger.Delay='PT15S'
    $system=New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Limited
    Register-ScheduledTask -TaskName 'Jenkins SI Controller' -Action $action -Trigger $trigger -Principal $system -Settings $settings -Description 'Start Jenkins at Windows boot without requiring sign-in; restart Java if it exits.' -Force|Out-Null
    $agentAction=New-ScheduledTaskAction -Execute $pwsh -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$supervisor`" -Role agent -InstallRoot `"$InstallRoot`"" -WorkingDirectory $InstallRoot
    $agentTrigger=New-ScheduledTaskTrigger -AtLogOn -User $AgentUser
    $agentTrigger.Delay='PT15S'
    $agentPrincipal=New-ScheduledTaskPrincipal -UserId $AgentUser -LogonType Interactive -RunLevel Limited
    Register-ScheduledTask -TaskName 'Jenkins SI Windows Agent' -Action $agentAction -Trigger $agentTrigger -Principal $agentPrincipal -Settings $settings -Description 'Connect the Windows packaging agent in its user desktop session and recover it after process exit.' -Force|Out-Null
    & "$InstallRoot/pipeline/tool/jenkins/enable-lan-firewall.ps1" -Port $config.port
    Start-ScheduledTask -TaskName 'Jenkins SI Controller'
    Start-ScheduledTask -TaskName 'Jenkins SI Windows Agent'
    @{success=$true;controllerTask='Jenkins SI Controller';controllerTrigger='AtStartup';agentTask='Jenkins SI Windows Agent';agentTrigger='AtLogOn';agentUser=$AgentUser;port=$config.port;firewallScope='LocalSubnet';configuredAtUtc=[DateTime]::UtcNow.ToString('o')}|
        ConvertTo-Json|Set-Content $resultFile -Encoding utf8
}catch{
    @{success=$false;error=$_.Exception.Message;configuredAtUtc=[DateTime]::UtcNow.ToString('o')}|ConvertTo-Json|Set-Content $resultFile -Encoding utf8
    throw
}
