[CmdletBinding()]
param([ValidateSet('prepare','build','report','diagnostics')][string]$Phase,[ValidateSet('x64','arm64')][string]$Architecture)
$ErrorActionPreference='Stop'
$workspace=$env:WORKSPACE
if($env:PARENT_BUILD -notmatch '^[1-9]\d*$' -or $env:INPUT_SHA256 -notmatch '^[0-9a-f]{64}$' -or $env:INPUT_REVISION -notmatch '^[0-9a-f]{64}$'){throw 'Invalid parent build identity.'}
if($Phase -eq 'prepare'){
    if((Get-FileHash "$workspace/ci-input.zip" -Algorithm SHA256).Hash.ToLowerInvariant() -ne $env:INPUT_SHA256){throw 'Parent input archive digest mismatch.'}
    if(-not (Test-Path "$workspace/input/build-record.json")){Expand-Archive -LiteralPath "$workspace/ci-input.zip" -DestinationPath "$workspace/input"}
    $record=Get-Content "$workspace/input/build-record.json" -Raw|ConvertFrom-Json
    if($record.buildId -ne $env:PARENT_BUILD -or $record.pipelineRevision -ne $env:INPUT_REVISION -or $record.startupMode -ne 'bundled-assets'){throw 'Parent input provenance mismatch.'}
    & "$workspace/input/ci/tool/jenkins/check-environment.ps1" -Role child -Architectures @($Architecture) -OutputDirectory "$workspace/input/environment" -CiRoot "$workspace/input/ci"
    $record.architecture=$Architecture
    $record|ConvertTo-Json -Depth 12|Set-Content "$workspace/input/build-record.json" -Encoding utf8
    $sdk=if($Architecture -eq $env:SI_NATIVE_ARCH){$env:SI_NATIVE_FLUTTER}else{$env:SI_X64_FLUTTER}
    $parallel=if($env:SI_MSVC_PARALLELISM){[int]$env:SI_MSVC_PARALLELISM}else{2}
    if($parallel -lt 1 -or $parallel -gt 8){throw 'Invalid MSVC parallelism.'}
    $settings=@{msvcParallelism=$parallel;cmakeParallelism=1;cxxflags=($env:CXXFLAGS+" /MP$parallel /FS").Trim()}
    $settings|ConvertTo-Json|Set-Content "$workspace/input/build-settings.json" -Encoding utf8
    $env:CXXFLAGS=$settings.cxxflags
    $base=if($env:SI_NATIVE_CACHE){$env:SI_NATIVE_CACHE}else{'C:\sj\n'}
    $vswhere=Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
    $compiler=(& $vswhere -latest -products '*' -property installationVersion|Out-String).Trim()
    & node "$workspace/input/ci/tool/jenkins/sync-native-cache.cjs" "$workspace/input" $base $Architecture $record.buildMode $sdk $compiler
    if($LASTEXITCODE -ne 0){throw 'Native source cache synchronization failed.'}
    return
}
$inputRoot="$workspace/input"
. "$inputRoot/ci/tool/jenkins/environment.ps1"
if(Test-Path "$inputRoot/environment/sdks.json"){Import-SiSdkSelection "$inputRoot/environment/sdks.json"}
$nativeRoot=(Get-Content "$inputRoot/native-root.txt" -Raw).Trim()
$env:WORKSPACE=$nativeRoot
$env:SI_OUTPUT_ROOT=$inputRoot
$env:SI_CI_ROOT="$inputRoot/ci"
$record=Get-Content "$nativeRoot/build-record.json" -Raw|ConvertFrom-Json
if($Phase -eq 'diagnostics'){
    New-Item -ItemType Directory -Force "$inputRoot/diagnostics"|Out-Null
    Copy-Item "$nativeRoot/app/build/package-preflight/*" "$inputRoot/diagnostics" -Recurse -Force -ErrorAction SilentlyContinue
    if(Test-Path "$inputRoot/smoke") {
        New-Item -ItemType Directory -Force "$inputRoot/diagnostics/smoke"|Out-Null
        Get-ChildItem "$inputRoot/smoke" -File | Where-Object Extension -in '.json','.log' |
            Copy-Item -Destination "$inputRoot/diagnostics/smoke" -Force
    }
    return
}
if($Phase -eq 'build'){
    $settings=Get-Content "$inputRoot/build-settings.json" -Raw|ConvertFrom-Json
    $env:CXXFLAGS=$settings.cxxflags
    $env:CMAKE_BUILD_PARALLEL_LEVEL=[string]$settings.cmakeParallelism
    Write-Host "Native compilation: persistent source path; MSVC /MP$($settings.msvcParallelism); CMake parallelism $($settings.cmakeParallelism)"
    $env:SI_PORTABLE_ONLY='true'
    $env:SI_PREGENERATED='true'
    $portBase=if($Architecture -eq 'x64'){38080}else{39080}
    $env:SI_RUNTIME_TEST_PORT=[string]$portBase
    $execution=@{architecture=$Architecture;parentBuild=$env:PARENT_BUILD;executorNumber=[int]$env:EXECUTOR_NUMBER;startedAtUtc=[DateTime]::UtcNow.ToString('o');runtimePortBase=$portBase;passed=$false}
    $watch=[Diagnostics.Stopwatch]::StartNew()
    try {
        & "$inputRoot/ci/tool/jenkins/build.ps1" -Phase package
        $execution.nativeCompletedAtUtc=[DateTime]::UtcNow.ToString('o')
        & "$inputRoot/ci/tool/jenkins/build.ps1" -Phase smoke
        $bundles=@(Get-ChildItem "$inputRoot/smoke" -Directory|Where-Object {Test-Path (Join-Path $_.FullName 'simultaneous_interpreter.exe')})
        if($bundles.Count -ne 1){throw 'Expected one smoke-test portable bundle.'}
        & "$inputRoot/ci/tool/test_packaged_web_runtime.ps1" -Bundle $bundles[0].FullName -OutputDirectory "$inputRoot/runtime-validation" -InitialPort ($portBase+40) -ShutdownTimeoutSeconds 45
        Copy-Item "$inputRoot/runtime-validation/report.json" "$inputRoot/artifacts/$Architecture.runtime-validation.json"
        $execution.passed=$true
    } finally {
        $execution.completedAtUtc=[DateTime]::UtcNow.ToString('o')
        $execution.durationSeconds=[Math]::Round($watch.Elapsed.TotalSeconds,3)
        New-Item -ItemType Directory -Force "$inputRoot/artifacts"|Out-Null
        $execution|ConvertTo-Json|Set-Content "$inputRoot/artifacts/$Architecture.execution.json" -Encoding utf8
    }
    return
}
$artifacts=@(Get-ChildItem "$inputRoot/artifacts" -File|ForEach-Object{@{name=$_.Name;sha256=(Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant()}})
@{schemaVersion=1;parentBuild=$env:PARENT_BUILD;inputSha256=$env:INPUT_SHA256;pipelineRevision=$record.pipelineRevision;architecture=$Architecture;buildMode=$record.buildMode;
  version=$record.fullVersion;appCommit=$record.appCommit;webCommit=$record.webCommit;nativeCache=(Get-Content "$inputRoot/cache-sync.json" -Raw|ConvertFrom-Json);buildSettings=(Get-Content "$inputRoot/build-settings.json" -Raw|ConvertFrom-Json);webResourceSha256=(Get-Content "$inputRoot/web-artifact/web-build.json" -Raw|ConvertFrom-Json).resourceSha256;artifacts=$artifacts}|
    ConvertTo-Json -Depth 10|Set-Content "$inputRoot/artifacts/child-result.json" -Encoding utf8
