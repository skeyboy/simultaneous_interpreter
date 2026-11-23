param([switch]$ValidateOnly)
$ErrorActionPreference='Stop'
$workspace=$env:WORKSPACE
$record=Get-Content "$workspace/build-record.json" -Raw|ConvertFrom-Json
$expectedWeb=Get-Content "$workspace/web-artifact/web-build.json" -Raw|ConvertFrom-Json
$expectedDigest=(Get-Content "$workspace/ci-input.sha256" -Raw).Trim()
$targets=if($record.architecture -eq 'universal'){@('x64','arm64')}else{@($record.architecture)}
foreach($target in $targets){
    $directory="$workspace/child-inputs/$target"
    $result=Get-Content "$directory/child-result.json" -Raw|ConvertFrom-Json
    if($result.parentBuild -ne $record.buildId -or $result.inputSha256 -ne $expectedDigest -or $result.pipelineRevision -ne $record.pipelineRevision -or
       $result.architecture -ne $target -or $result.buildMode -ne $record.buildMode -or $result.version -ne $record.fullVersion -or
       $result.appCommit -ne $record.appCommit -or $result.webCommit -ne $record.webCommit -or $result.webResourceSha256 -ne $expectedWeb.resourceSha256){throw "Child provenance mismatch: $target"}
    foreach($file in $result.artifacts){
        if([IO.Path]::GetFileName($file.name) -ne $file.name){throw 'Unsafe child artifact filename.'}
        if((Get-FileHash "$directory/$($file.name)" -Algorithm SHA256).Hash.ToLowerInvariant() -ne $file.sha256){throw "Child artifact digest mismatch: $target"}
    }
}
if($ValidateOnly){Write-Host 'Architecture input provenance and artifact hashes verified.';return}
New-Item -ItemType Directory -Force "$workspace/artifacts"|Out-Null
foreach($target in $targets){
    $directory="$workspace/child-inputs/$target"
    Copy-Item "$directory/*" "$workspace/artifacts" -Force -Exclude child-result.json,startup-smoke.json
    Copy-Item "$directory/child-result.json" "$workspace/artifacts/$target.child-result.json"
    Copy-Item "$directory/startup-smoke.json" "$workspace/artifacts/$target.startup-smoke.json"
}
$app="$workspace/app"
# Release installers prioritize download size; keep Debug iteration fast.
$compression=if($record.buildMode -eq 'release'){'release'}else{'fast'}
Write-Host "Installer compression profile: $compression (application mode: $($record.buildMode))"
if($record.architecture -eq 'universal'){
    $x64=@(Get-ChildItem "$workspace/artifacts/*-windows-x64-$($record.buildMode)-portable.zip")
    $arm64=@(Get-ChildItem "$workspace/artifacts/*-windows-arm64-$($record.buildMode)-portable.zip")
    if($x64.Count -ne 1 -or $arm64.Count -ne 1){throw 'Missing architecture package.'}
    & "$app/tool/package_windows_universal.ps1" -BuildMode $record.buildMode -X64Package $x64[0].FullName -Arm64Package $arm64[0].FullName -OutputDirectory "$workspace/artifacts" -StageRoot "$workspace/stage" -Compression $compression -RepairDependencies
    $inputs=@(Get-ChildItem "$workspace/artifacts/*-universal-$($record.buildMode).inputs.json")
    if($inputs.Count -ne 1){throw 'Universal package input record missing.'}
    . "$app/tool/windows/inno_setup.ps1"
    $compiler=Find-CompatibleInnoSetup
    if(-not $compiler){throw 'Inno Setup compiler missing for installation verification.'}
    $validation=@(& "$app/tool/test_universal_install.ps1" -InputsFile $inputs[0].FullName -IsccPath $compiler -OutputDirectory "$workspace/install-validation")
    $validation|Write-Output
    $reportLine=@($validation|Where-Object {$_ -is [string] -and $_.StartsWith('Report: ')})
    if(-not $reportLine.Count){throw 'Universal installation verification report missing.'}
    Copy-Item (Join-Path $reportLine[-1].Substring(8) 'report.json') "$workspace/artifacts/universal-install.json"
}else{
    $target=$record.architecture
    $zip=@(Get-ChildItem "$workspace/artifacts/*-windows-$target-$($record.buildMode)-portable.zip")
    if($zip.Count -ne 1){throw 'Expected one portable package.'}
    Expand-Archive -LiteralPath $zip[0].FullName -DestinationPath "$workspace/repack"
    $bundle=@(Get-ChildItem "$workspace/repack" -Directory)
    if($bundle.Count -ne 1){throw 'Expected one portable bundle.'}
    $configuration=if($record.buildMode -eq 'debug'){'Debug'}else{'Release'}
    $destination="$app/apps/desktop/build/windows/$target/runner/$configuration"
    New-Item -ItemType Directory -Force $destination|Out-Null
    Copy-Item "$($bundle[0].FullName)/*" $destination -Recurse -Force
    & "$app/tool/package_windows.ps1" -SkipBuild -Architecture $target -BuildMode $record.buildMode -ReleaseVersion $record.version -BuildNumber $record.buildNumber -OutputDirectory "$workspace/artifacts" -StageRoot "$workspace/stage" -Compression $compression -RepairDependencies
}
Write-Host 'Child packages verified; final installer and checksums assembled by the main pipeline.'
