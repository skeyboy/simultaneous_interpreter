$ErrorActionPreference = 'Stop'
$root = Join-Path ([IO.Path]::GetTempPath()) ('si-oss-notify-' + [Guid]::NewGuid().ToString('N'))
$prior = @{}
$keys = @('WORKSPACE','SI_BUILD_STATUS','SI_UPLOAD_OSS','LARK_BUILD_WEBHOOK','SI_PUBLIC_BASE_URL','BUILD_URL','JENKINS_LOGIN_USERNAME','JENKINS_LOGIN_PASSWORD','SI_NOTIFY_FAILURES')
foreach ($key in $keys) { $prior[$key] = [Environment]::GetEnvironmentVariable($key) }
try {
    New-Item -ItemType Directory "$root/artifacts" -Force | Out-Null
    $env:WORKSPACE=$root
    $env:SI_BUILD_STATUS='SUCCESS'
    $env:SI_UPLOAD_OSS='true'
    $env:LARK_BUILD_WEBHOOK='https://example.invalid/hook'
    $env:SI_PUBLIC_BASE_URL='https://ci.example.com/'
    $env:BUILD_URL='https://ci.example.com/job/app/1/'
    $env:JENKINS_LOGIN_USERNAME='fixture'
    $env:JENKINS_LOGIN_PASSWORD='fixture'
    $env:SI_NOTIFY_FAILURES='false'
    $sent=[Collections.Generic.List[string]]::new()
    function Invoke-RestMethod {
        param($Uri,$Method,$ContentType,$Body,$TimeoutSec)
        $sent.Add([Text.Encoding]::UTF8.GetString($Body))
        return [pscustomobject]@{code=0}
    }
    foreach ($receipt in @($null,@{status='FAILED'},@{status='SUCCESS';publicUrl='https://wrong.example/'})) {
        if ($null -ne $receipt) { $receipt | ConvertTo-Json | Set-Content "$root/artifacts/oss-upload.json" }
        $blocked=$false
        try { & "$PSScriptRoot/jenkins/notify.ps1" } catch { $blocked=$true }
        if (-not $blocked -or $sent.Count) { throw 'Invalid receipt allowed success notification.' }
    }
    @{status='SUCCESS';publicUrl='https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe'} | ConvertTo-Json | Set-Content "$root/artifacts/oss-upload.json"
    & "$PSScriptRoot/jenkins/notify.ps1"
    if ($sent.Count -ne 1 -or $sent[0] -notmatch 'https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe') { throw 'Missing fixed download link.' }
    $env:SI_UPLOAD_OSS='false'
    & "$PSScriptRoot/jenkins/notify.ps1"
    if ($sent.Count -ne 2 -or $sent[1] -match 'cdn.pnutsai.com') { throw 'Unrequested upload advertised an OSS link.' }
    $env:SI_BUILD_STATUS='FAILURE'
    & "$PSScriptRoot/jenkins/notify.ps1"
    if ($sent.Count -ne 2) { throw 'Upload failure sent a success notification.' }
    Write-Host 'OSS notification checks passed: missing/failed/invalid receipts blocked, verified URL included, optional upload and failure suppression preserved.'
} finally {
    foreach ($key in $keys) { [Environment]::SetEnvironmentVariable($key,$prior[$key]) }
    if (([IO.Path]::GetFullPath($root)).StartsWith([IO.Path]::GetTempPath())) { Remove-Item -LiteralPath $root -Recurse -Force }
}
