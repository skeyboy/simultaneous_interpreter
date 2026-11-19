$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'jenkins/public_url.ps1')
$lan = Resolve-SiPublicBaseUrl -ControllerUrl 'http://localhost:18080/' -LanAddress '192.168.1.5'
if ($lan -ne 'http://192.168.1.5:18080/') { throw 'LAN address replacement failed.' }
$moved = Resolve-SiPublicBaseUrl -ControllerUrl 'http://localhost:18080/' -LanAddress '192.168.2.8'
if ($moved -eq $lan) { throw 'LAN address must be resolved for every notification.' }
$external = Resolve-SiPublicBaseUrl -ConfiguredUrl 'https://ci.example.com/jenkins' -LanAddress '192.168.1.5'
if ($external -ne 'https://ci.example.com/jenkins/') { throw 'External URL must take precedence.' }
$download = ConvertTo-SiPublicUrl -Url 'http://localhost:18080/job/app/12/artifact/artifacts/a%2Bb.exe' -BaseUrl $external -ControllerUrl 'http://localhost:18080/'
if ($download -ne 'https://ci.example.com/jenkins/job/app/12/artifact/artifacts/a%2Bb.exe') { throw 'Download path or encoding was lost.' }
if ((ConvertTo-SiPublicUrl -Url $download -BaseUrl $external -ControllerUrl 'http://localhost:18080/') -ne $download) { throw 'A finalized external URL must not duplicate its reverse-proxy prefix.' }
foreach ($invalid in @('http://localhost:18080/','http://127.0.0.1/','https://user:pass@example.com/','https://ci.example.com/?token=secret')) {
    $rejected = $false
    try { Resolve-SiPublicBaseUrl -ConfiguredUrl $invalid | Out-Null } catch { $rejected = $true }
    if (-not $rejected) { throw 'Invalid publishing URL was accepted.' }
}
Write-Host 'Jenkins URLs: dynamic LAN, external priority, reverse-proxy prefix, encoded downloads and invalid URL checks passed.'
