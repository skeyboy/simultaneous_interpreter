# Process-local SDK selection. Persistent migration goes through configure-environment.ps1.
function Import-SiSdkSelection([string]$ReportPath) {
    $report=Get-Content -LiteralPath $ReportPath -Raw|ConvertFrom-Json
    foreach($entry in $report.sdks.PSObject.Properties) {
        $key=if($entry.Name -eq $env:SI_NATIVE_ARCH){'SI_NATIVE_FLUTTER'}else{'SI_X64_FLUTTER'}
        [Environment]::SetEnvironmentVariable($key,$entry.Value.root,'Process')
    }
}
function Invoke-SiSdkCheck([string[]]$Architectures,[string]$ReportPath,[string]$CiRoot) {
    $roots=@{}
    foreach($arch in $Architectures){$roots[$arch]=if($arch -eq $env:SI_NATIVE_ARCH){$env:SI_NATIVE_FLUTTER}else{$env:SI_X64_FLUTTER}}
    $inputPath="$ReportPath.input.json"
    Remove-Item -LiteralPath $ReportPath -ErrorAction SilentlyContinue
    @{roots=$roots;registry=$env:SI_SDK_REGISTRY}|ConvertTo-Json -Depth 4|Set-Content $inputPath -Encoding utf8
    try {
        $output=& node "$CiRoot/tool/jenkins/sdk.cjs" check "$CiRoot/config/build-environment.json" $inputPath $ReportPath 2>&1|Out-String
        if($LASTEXITCODE -ne 0){throw "SDK validation failed: $($output.Trim()). Register/migrate SDKs explicitly; do not retry builds unchanged."}
        Import-SiSdkSelection $ReportPath
        $selection=Get-Content $ReportPath -Raw|ConvertFrom-Json
        foreach($entry in $selection.sdks.PSObject.Properties){Write-Host "[environment] $($entry.Name) Flutter $($entry.Value.flutterVersion): $($entry.Value.root); repaired=$($entry.Value.repaired)"}
    } finally {Remove-Item -LiteralPath $inputPath -ErrorAction SilentlyContinue}
}
