[CmdletBinding()]
param([ValidateSet('resolve','web','check','package','smoke','finalize')][string]$Phase)
$ErrorActionPreference = 'Stop'
$ciRoot = $env:SI_CI_ROOT
$workspace = $env:WORKSPACE
$outputRoot = if ($env:SI_OUTPUT_ROOT) { $env:SI_OUTPUT_ROOT } else { $workspace }
$processDirectory = Join-Path $workspace '.ci-processes'
New-Item -ItemType Directory -Force $processDirectory | Out-Null
@{id=$PID;started=(Get-Process -Id $PID).StartTime.ToUniversalTime().ToString('o');phase=$Phase} | ConvertTo-Json | Set-Content "$processDirectory/$Phase.json" -Encoding utf8
function Invoke-Checked([scriptblock]$Action) {
    & $Action
    if ($LASTEXITCODE -ne 0) { throw "Command failed: exit $LASTEXITCODE" }
}
function Use-Flutter([string]$Root) {
    if (-not (Test-Path -LiteralPath "$Root/bin/flutter.bat")) { throw "Flutter SDK missing: $Root" }
    $env:PATH = "$Root/bin;$script:originalPath"
    $env:FLUTTER_ROOT = $Root
}
$originalPath = $env:PATH
. (Join-Path $PSScriptRoot 'environment.ps1')
if(Test-Path "$workspace/environment/sdks.json"){Import-SiSdkSelection "$workspace/environment/sdks.json"}
if ($Phase -eq 'resolve') {
    Invoke-Checked { node "$ciRoot/tool/jenkins/record.cjs" $workspace $ciRoot }
    # The deployed, checksummed toolset is independent from the selected app ref.
    # This allows rebuilding older application sources with the CI adapter.
    Copy-Item "$ciRoot/tool/*" "$workspace/app/tool" -Recurse -Force
    Copy-Item "$ciRoot/config/web-build.json" "$workspace/app/config/web-build.json" -Force
    $resolved = Get-Content "$workspace/build-record.json" -Raw | ConvertFrom-Json
    @{appBranch=$resolved.appBranch;appCommit=$resolved.appCommit;webRepository="$workspace/web-source";webObjectRepository=$env:SI_CATALOG_GIT} |
        ConvertTo-Json | Set-Content "$workspace/app/build-source-context.json" -Encoding utf8
    return
}
$record = Get-Content "$workspace/build-record.json" -Raw | ConvertFrom-Json
$app = "$workspace/app"
Use-Flutter $env:SI_NATIVE_FLUTTER
Push-Location $app
try {
    switch ($Phase) {
        'web' {
            # CI bookkeeping is not an input to Vite. Remove it from this child
            # process so job IDs do not invalidate all local Web caches.
            $webCacheDirectory = "$env:SI_CACHE/web"
            . (Join-Path $PSScriptRoot 'web_environment.ps1')
            Clear-SiWebBuildEnvironment
            & "$app/tool/build_web.ps1" -Mode $record.buildMode -WebBranch $record.webBranch -WebCommit $record.webCommit `
                -NpmScript $record.npmScript.name -AppBranch $record.appBranch -SourceRepository "$workspace/web-source" `
                -ArtifactDirectory "$workspace/web-artifact" -Offline -CacheDirectory $webCacheDirectory
            $manifest = Get-Content "$workspace/web-artifact/web-build.json" -Raw | ConvertFrom-Json
            if ($manifest.webCommit -ne $record.webCommit -or $manifest.npmScript.sha256 -ne $record.npmScript.sha256) { throw 'Built Web identity differs from resolved input.' }
        }
        'check' {
            Invoke-Checked { flutter --no-version-check pub get }
            Invoke-Checked { dart run tool/generate.dart }
            Invoke-Checked { dart run tool/check.dart }
        }
        'package' {
            $targets = if ($record.architecture -eq 'universal') { @('arm64','x64') } else { @($record.architecture) }
            foreach ($target in $targets) {
                $sdk = if ($target -eq $env:SI_NATIVE_ARCH) { $env:SI_NATIVE_FLUTTER } else { $env:SI_X64_FLUTTER }
                if ($target -eq 'arm64' -and $env:SI_NATIVE_ARCH -ne 'arm64') { throw 'Native ARM64 builder required.' }
                Use-Flutter $sdk
                $portable = $env:SI_PORTABLE_ONLY -eq 'true'
                & "$app/tool/package_windows.ps1" -Architecture $target -BuildMode $record.buildMode -ReleaseVersion $record.version `
                    -BuildNumber $record.buildNumber -PrebuiltWebDirectory "$workspace/web-artifact" -OutputDirectory "$outputRoot/artifacts" -StageRoot "$outputRoot/stage" -RepairDependencies -PortableOnly:$portable -UsePreGeneratedSources:($env:SI_PREGENERATED -eq 'true')
                & "$app/tool/test_windows_webview_callback.ps1" -Workspace $app -Architecture $target
            }
            if ($record.architecture -eq 'universal') {
                $x64 = @(Get-ChildItem "$workspace/artifacts/*-windows-x64-$($record.buildMode)-portable.zip")
                $arm = @(Get-ChildItem "$workspace/artifacts/*-windows-arm64-$($record.buildMode)-portable.zip")
                if ($x64.Count -ne 1 -or $arm.Count -ne 1) { throw 'Expected one package per architecture.' }
                & "$app/tool/package_windows_universal.ps1" -BuildMode $record.buildMode -X64Package $x64[0].FullName -Arm64Package $arm[0].FullName -OutputDirectory "$workspace/artifacts" -RepairDependencies
            }
        }
        'finalize' {
            . (Join-Path $PSScriptRoot 'public_url.ps1')
            $publicBase = Resolve-SiPublicBaseUrl
            $record.buildUrl = ConvertTo-SiPublicUrl -Url $record.buildUrl -BaseUrl $publicBase
            if ($record.PSObject.Properties['children']) {
                foreach ($child in $record.children.PSObject.Properties) {
                    $child.Value.url = ConvertTo-SiPublicUrl -Url $child.Value.url -BaseUrl $publicBase
                }
            }
            $record.status = $env:SI_BUILD_STATUS
            if(Test-Path "$workspace/environment/report.json") {
                $record|Add-Member -NotePropertyName environment -NotePropertyValue (Get-Content "$workspace/environment/report.json" -Raw|ConvertFrom-Json) -Force
            }
            $oss = @{requested=($env:SI_UPLOAD_OSS -eq 'true');status='NOT_REQUESTED'}
            if ($oss.requested) {
                $oss.status = 'NOT_ATTEMPTED'
                if (Test-Path "$workspace/artifacts/oss-upload.json") {
                    $receipt = Get-Content "$workspace/artifacts/oss-upload.json" -Raw | ConvertFrom-Json
                    $oss.status = $receipt.status
                    if ($receipt.status -eq 'SUCCESS') { $oss.publicUrl = $receipt.publicUrl }
                }
            }
            $record | Add-Member -NotePropertyName ossUpload -NotePropertyValue $oss -Force
            $record | Add-Member -NotePropertyName completedAt -NotePropertyValue ([DateTime]::UtcNow.ToString('o')) -Force
            $files = @(Get-ChildItem "$workspace/artifacts" -File -ErrorAction SilentlyContinue | Where-Object Extension -in '.exe','.zip','.sha256' | ForEach-Object {
                @{name=$_.Name;sha256=(Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLowerInvariant();url="$($publicBase)downloads/$($record.buildId)/$([Uri]::EscapeDataString($_.Name))"}
            })
            $record | Add-Member -NotePropertyName artifacts -NotePropertyValue $files -Force
            $record | ConvertTo-Json -Depth 10 | Set-Content "$workspace/build-record.json" -Encoding utf8
            Copy-Item "$workspace/build-record.json" "$env:SI_RECORDS/$($record.buildId).json" -Force
        }
        'smoke' {
            $target = if ($record.architecture -eq 'universal') { $env:SI_NATIVE_ARCH } else { $record.architecture }
            $packages = @(Get-ChildItem "$outputRoot/artifacts/*-windows-$target-$($record.buildMode)-portable.zip")
            if ($packages.Count -ne 1) { throw 'Expected one portable package for startup verification.' }
            $port=if($env:SI_RUNTIME_TEST_PORT){[int]$env:SI_RUNTIME_TEST_PORT}else{0}
            & "$ciRoot/tool/jenkins/smoke.ps1" -Package $packages[0].FullName -Directory "$outputRoot/smoke" -WebCommit $record.webCommit -BuildMode $record.buildMode -InitialPort $port
            Copy-Item "$outputRoot/smoke/report.json" "$outputRoot/artifacts/startup-smoke.json"
        }
    }
} finally { Pop-Location; $env:PATH = $originalPath }
