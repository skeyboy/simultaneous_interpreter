[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidatePattern('^[0-9a-f]{40}$')][string]$WebCommit,
    [string]$WebMode = 'production',
    [ValidateSet('x64','arm64')][string]$Architecture = 'arm64',
    [string]$ReleaseVersion = '', [int]$BuildNumber = 0,
    [string]$OutputDirectory = '', [switch]$OfflineWeb
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root ('build/packaging-benchmark-' + [Guid]::NewGuid().ToString('N')) }
if (Test-Path -LiteralPath $OutputDirectory) { throw 'Benchmark output must be a new directory; existing measurements are preserved.' }
New-Item -ItemType Directory -Path $OutputDirectory | Out-Null
. (Join-Path $PSScriptRoot 'windows/package_version.ps1')
$identity = Resolve-WindowsPackageVersion -Workspace $root -ReleaseVersion $ReleaseVersion -BuildNumber $BuildNumber
$parameters = @{
    Architecture=$Architecture; BuildMode='release'; ReleaseVersion=$identity.Version; BuildNumber=$identity.BuildNumber
    WebCommit=$WebCommit; WebMode=$WebMode; OfflineWeb=$OfflineWeb
    WebCacheDirectory=(Join-Path $OutputDirectory 'web-cache')
}
$results = @()
foreach ($name in @('cold','warm','fast')) {
    $output = Join-Path $OutputDirectory $name
    $arguments = $parameters.Clone()
    $arguments.OutputDirectory = $output
    if ($name -eq 'fast') {
        # Repackage exactly the same binaries to isolate compression cost.
        $arguments.Remove('WebCommit'); $arguments.Remove('WebMode'); $arguments.Remove('OfflineWeb')
        $arguments.Remove('WebCacheDirectory'); $arguments.SkipBuild=$true; $arguments.Compression='fast'
    }
    $watch = [Diagnostics.Stopwatch]::StartNew()
    & (Join-Path $PSScriptRoot 'package_windows.ps1') @arguments *>&1 | Tee-Object -FilePath (Join-Path $OutputDirectory "$name.log")
    $seconds = $watch.Elapsed.TotalSeconds
    $timingFile = @(Get-ChildItem -LiteralPath $output -Filter '*.timings.json' | Where-Object Name -NotLike '*.web-timings.json')
    if ($timingFile.Count -ne 1) { throw "Missing package timings: $name" }
    $timing = Get-Content -LiteralPath $timingFile[0].FullName -Raw | ConvertFrom-Json
    if (-not $timing.success) { throw "Package failed: $name" }
    $results += [pscustomobject]@{name=$name; wallSeconds=[Math]::Round($seconds,3); timing=$timing; directory=$output}
}
& (Join-Path $PSScriptRoot 'verify_packaging_benchmark.ps1') -Directory $OutputDirectory
if (-not $?) { throw 'Benchmark payload verification failed' }
$summary = [pscustomobject]@{
    version=$identity.FullVersion; architecture=$Architecture; webCommit=$WebCommit; offline=[bool]$OfflineWeb
    cacheSpeedup=[Math]::Round($results[0].wallSeconds/$results[1].wallSeconds,3)
    cacheSavedPercent=[Math]::Round(100*(1-$results[1].wallSeconds/$results[0].wallSeconds),2)
    runs=$results
}
$summary | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $OutputDirectory 'summary.json') -Encoding utf8
$summary | Format-List version,architecture,webCommit,cacheSpeedup,cacheSavedPercent
Write-Host "Benchmark results: $OutputDirectory"
