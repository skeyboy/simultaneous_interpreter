[CmdletBinding()]
param([string]$InstallRoot='C:/si-jenkins',[string]$NativeFlutter,[string]$X64Flutter)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/api.ps1"
$root=(Resolve-Path "$PSScriptRoot/../..").Path
$configPath="$InstallRoot/installation.json"
$config=Get-Content $configPath -Raw|ConvertFrom-Json
if(-not $NativeFlutter){$NativeFlutter=$config.environment.SI_NATIVE_FLUTTER}
if(-not $X64Flutter){$X64Flutter=$config.environment.SI_X64_FLUTTER}
$state=Invoke-SiJenkins -InstallRoot $InstallRoot -Path scriptText -Method Post -Body @{script="def j=jenkins.model.Jenkins.get();println(groovy.json.JsonOutput.toJson([idle:!j.getAllItems(org.jenkinsci.plugins.workflow.job.WorkflowJob).any{it.isBuilding()} && j.queue.items.length==0]))"}
if($state -is [string]){$state=$state|ConvertFrom-Json}
if(-not $state.idle){throw 'Wait until Jenkins builds and queue are idle before SDK migration.'}
$stamp=[DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-ffff')
$history="$InstallRoot/environment-history/$stamp";New-Item -ItemType Directory -Force $history|Out-Null
Copy-Item $configPath "$history/installation.json"
$registry="$InstallRoot/sdk-registry.json"
$hadRegistry=Test-Path $registry
if($hadRegistry){Copy-Item $registry "$history/sdk-registry.json"}
$roots=@{};$roots[$config.environment.SI_NATIVE_ARCH]=$NativeFlutter
if($config.architectures -contains 'x64' -and $config.environment.SI_NATIVE_ARCH -ne 'x64'){$roots.x64=$X64Flutter}
$roots|ConvertTo-Json|Set-Content "$history/request.json" -Encoding utf8
& node "$root/tool/jenkins/sdk.cjs" register "$root/config/build-environment.json" "$history/request.json" "$history/validated-registry.json"
if($LASTEXITCODE -ne 0){throw 'SDK registration rejected; active configuration was not changed.'}
$validated=Get-Content "$history/validated-registry.json" -Raw|ConvertFrom-Json
$config.environment.SI_NATIVE_FLUTTER=$validated.sdks.($config.environment.SI_NATIVE_ARCH).root
if($validated.sdks.x64 -and $config.environment.SI_NATIVE_ARCH -ne 'x64'){$config.environment.SI_X64_FLUTTER=$validated.sdks.x64.root}
$config.environment|Add-Member -NotePropertyName SI_SDK_REGISTRY -NotePropertyValue $registry -Force
$oldNode=Invoke-SiJenkins -InstallRoot $InstallRoot -Path scriptText -Method Post -Body @{script="def e=jenkins.model.Jenkins.get().getNode('windows-local').nodeProperties.get(hudson.slaves.EnvironmentVariablesNodeProperty).envVars;println(groovy.json.JsonOutput.toJson(['SI_NATIVE_FLUTTER','SI_X64_FLUTTER','SI_SDK_REGISTRY'].collectEntries{[(it):e[it]]}))"}
if($oldNode -is [string]){$oldNode=$oldNode|ConvertFrom-Json}
$oldNode|ConvertTo-Json|Set-Content "$history/node.json" -Encoding utf8
function Set-NodeSdk($Values) {
    $encoded=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes(($Values|ConvertTo-Json -Compress)))
    $script="def j=jenkins.model.Jenkins.get();def n=j.getNode('windows-local');def e=n.nodeProperties.get(hudson.slaves.EnvironmentVariablesNodeProperty).envVars;def values=new groovy.json.JsonSlurper().parseText(new String('$encoded'.decodeBase64(),'UTF-8'));values.each{k,v-> if(v==null){e.remove(k)}else{e.put(k,v.toString())}};n.save();assert values.every{k,v->e[k]==v};println('SDK_NODE_UPDATED')"
    $result=Invoke-SiJenkins -InstallRoot $InstallRoot -Path scriptText -Method Post -Body @{script=$script}
    if($result -notmatch 'SDK_NODE_UPDATED'){throw 'Jenkins node SDK update failed'}
}
try {
    Copy-Item "$history/validated-registry.json" $registry -Force
    $config|ConvertTo-Json -Depth 10|Set-Content $configPath -Encoding utf8
    Set-NodeSdk @{SI_NATIVE_FLUTTER=$config.environment.SI_NATIVE_FLUTTER;SI_X64_FLUTTER=$config.environment.SI_X64_FLUTTER;SI_SDK_REGISTRY=$registry}
    @{changedAt=[DateTime]::UtcNow.ToString('o');registry=$registry;node='windows-local';passed=$true}|ConvertTo-Json|Set-Content "$history/result.json"
    Write-Host "SDK paths, versions and executable hashes registered; Jenkins node synchronized. Backup: $history"
} catch {
    Copy-Item "$history/installation.json" $configPath -Force
    if($hadRegistry){Copy-Item "$history/sdk-registry.json" $registry -Force}else{Remove-Item $registry -ErrorAction SilentlyContinue}
    $values=@{};foreach($entry in $oldNode.PSObject.Properties){$values[$entry.Name]=$entry.Value}
    Set-NodeSdk $values
    throw
}
