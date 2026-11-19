$ErrorActionPreference='Stop'
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('si-jenkins-merge-'+[Guid]::NewGuid().ToString('N'))
$previous=$env:WORKSPACE
try{
    New-Item -ItemType Directory -Force "$fixture/web-artifact","$fixture/child-inputs/x64","$fixture/child-inputs/arm64"|Out-Null
    $record=@{buildId='9';pipelineRevision=('a'*64);architecture='universal';buildMode='debug';fullVersion='1.2.3+11';appCommit=('b'*40);webCommit=('c'*40)}
    $record|ConvertTo-Json|Set-Content "$fixture/build-record.json" -Encoding utf8
    @{resourceSha256=('d'*64)}|ConvertTo-Json|Set-Content "$fixture/web-artifact/web-build.json" -Encoding utf8
    'e'*64|Set-Content "$fixture/ci-input.sha256"
    foreach($target in 'x64','arm64'){
        [IO.File]::WriteAllText("$fixture/child-inputs/$target/$target.zip",'verified payload')
        @{parentBuild='9';inputSha256=('e'*64);pipelineRevision=('a'*64);architecture=$target;buildMode='debug';version='1.2.3+11';appCommit=('b'*40);webCommit=('c'*40);webResourceSha256=('d'*64);
          artifacts=@(@{name="$target.zip";sha256=(Get-FileHash "$fixture/child-inputs/$target/$target.zip" -Algorithm SHA256).Hash.ToLowerInvariant()})}|
            ConvertTo-Json -Depth 5|Set-Content "$fixture/child-inputs/$target/child-result.json" -Encoding utf8
    }
    $env:WORKSPACE=$fixture
    & "$PSScriptRoot/jenkins/merge.ps1" -ValidateOnly
    $file="$fixture/child-inputs/arm64/child-result.json"
    $child=Get-Content $file -Raw|ConvertFrom-Json
    $child.parentBuild='8';$child|ConvertTo-Json -Depth 5|Set-Content $file -Encoding utf8
    $rejected=$false;try{& "$PSScriptRoot/jenkins/merge.ps1" -ValidateOnly}catch{$rejected=$true}
    if(-not $rejected){throw 'Cross-build architecture output was accepted.'}
    $child.parentBuild='9';$child|ConvertTo-Json -Depth 5|Set-Content $file -Encoding utf8
    [IO.File]::AppendAllText("$fixture/child-inputs/arm64/arm64.zip",'tampered')
    $rejected=$false;try{& "$PSScriptRoot/jenkins/merge.ps1" -ValidateOnly}catch{$rejected=$true}
    if(-not $rejected){throw 'Tampered architecture output was accepted.'}
    Write-Host 'Jenkins aggregation: matched inputs, cross-build rejection and tampered package rejection passed.'
}finally{
    $env:WORKSPACE=$previous
    if(-not [IO.Path]::GetFullPath($fixture).StartsWith([IO.Path]::GetFullPath([IO.Path]::GetTempPath()),[StringComparison]::OrdinalIgnoreCase)){throw 'Unsafe fixture cleanup'}
    Remove-Item -LiteralPath $fixture -Recurse -Force
}
