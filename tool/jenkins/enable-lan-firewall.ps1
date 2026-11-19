# Run from an elevated PowerShell when other LAN devices cannot reach Jenkins.
[CmdletBinding()]
param([int]$Port = 18080)
$ErrorActionPreference = 'Stop'
$principal = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Run this script in an Administrator PowerShell to add the LAN-only firewall rule.' }
$name = "SimultaneousInterpreter-Jenkins-$Port"
if (-not (Get-NetFirewallRule -Name $name -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name $name -DisplayName "Jenkins SI LAN TCP $Port" -Direction Inbound -Action Allow -Protocol TCP -LocalPort $Port -RemoteAddress LocalSubnet -Profile Any | Out-Null
}
Write-Host "Jenkins TCP $Port is allowed from LocalSubnet only."
