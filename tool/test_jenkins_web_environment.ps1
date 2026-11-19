$ErrorActionPreference='Stop'
. "$PSScriptRoot/jenkins/web_environment.ps1"
$original=@{};Get-ChildItem Env:|ForEach-Object{$original[$_.Name]=$_.Value}
try{
    $env:BUILD_DISPLAY_NAME='#42 version';$env:RUN_DISPLAY_URL='http://ci/job/app/42/';$env:JOB_DISPLAY_URL='http://ci/job/app/'
    $env:JENKINS_TEST_SECRET='do-not-pass';$env:SI_CI_ROOT='snapshot-42';$env:NODE_EXTRA_CA_CERTS='keep-cert';$env:VITE_API_URL='https://api.example.com'
    Clear-SiWebBuildEnvironment
    if($env:BUILD_DISPLAY_NAME -or $env:RUN_DISPLAY_URL -or $env:JOB_DISPLAY_URL -or $env:JENKINS_TEST_SECRET -or $env:SI_CI_ROOT){throw 'CI-only metadata leaked into Web build inputs.'}
    if($env:NODE_EXTRA_CA_CERTS -ne 'keep-cert' -or $env:VITE_API_URL -ne 'https://api.example.com'){throw 'Meaningful Node/Vite environment was removed.'}
    Write-Host 'Jenkins Web environment: run/display metadata removed; Node certificates and Vite inputs preserved.'
}finally{
    Get-ChildItem Env:|Where-Object {-not $original.ContainsKey($_.Name)}|ForEach-Object{[Environment]::SetEnvironmentVariable($_.Name,$null,'Process')}
    foreach($key in $original.Keys){[Environment]::SetEnvironmentVariable($key,$original[$key],'Process')}
}
