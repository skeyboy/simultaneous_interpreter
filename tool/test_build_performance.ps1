$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/build_performance.ps1')
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('si-tool-cache-test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $fixture | Out-Null
$testCacheState = @{downloads=0;signatures=0;fail=$false}
function Get-AuthenticodeSignature([string]$FilePath) {
    $testCacheState.signatures++
    $valid = [IO.File]::ReadAllText($FilePath) -eq 'signed-fixture'
    return [pscustomobject]@{Status=$(if($valid){'Valid'}else{'HashMismatch'});SignerCertificate=[pscustomobject]@{Subject='O=Microsoft Corporation'}}
}
function Invoke-WebRequest {
    param($Uri,$OutFile,[switch]$UseBasicParsing,$TimeoutSec)
    $testCacheState.downloads++
    if ($testCacheState.fail) { throw 'Simulated download failure' }
    [IO.File]::WriteAllText($OutFile,'signed-fixture')
}
function Assert($Condition,[string]$Message) { if(-not $Condition){throw $Message} }
try {
    $file = Get-CachedWebViewBootstrapper -CacheDirectory $fixture
    Get-CachedWebViewBootstrapper -CacheDirectory $fixture | Out-Null
    Assert ($testCacheState.downloads -eq 1 -and $testCacheState.signatures -eq 2) 'Warm cache must verify signature without downloading'
    [IO.File]::WriteAllText($file,'corrupt')
    Get-CachedWebViewBootstrapper -CacheDirectory $fixture | Out-Null
    Assert ($testCacheState.downloads -eq 2) 'Corrupt tools must be replaced'
    [IO.File]::SetLastWriteTimeUtc($file,[DateTime]::UtcNow.AddDays(-8))
    Get-CachedWebViewBootstrapper -CacheDirectory $fixture | Out-Null
    Assert ($testCacheState.downloads -eq 3) 'Expired rolling download must refresh'
    $testCacheState.fail=$true; $rejected=$false
    try { Get-CachedWebViewBootstrapper -CacheDirectory $fixture -Refresh | Out-Null } catch { $rejected=$true }
    Assert $rejected 'Refresh failure must stop instead of silently using stale tools'
    Assert ([IO.File]::ReadAllText($file) -eq 'signed-fixture') 'Failed refresh must preserve valid cached bytes'
    Assert (@(Get-ChildItem -LiteralPath $fixture -Filter '*.exe').Count -eq 1) 'Partial downloads must be removed'
    $downloadsBeforeLock = $testCacheState.downloads
    $held = [IO.File]::Open((Join-Path $fixture 'webview.lock'), 'Open', 'ReadWrite', 'None')
    try {
        $busy = $false
        try { Get-CachedWebViewBootstrapper -CacheDirectory $fixture -LockWaitSeconds 0 | Out-Null }
        catch { $busy = $_.Exception.Message -like '*cache is busy*' }
        Assert $busy 'Busy tool cache must produce an actionable bounded failure'
        Assert ($testCacheState.downloads -eq $downloadsBeforeLock) 'Busy cache must not start a competing download'
    } finally { $held.Dispose() }
    Write-Host 'Tool cache: verified reuse, corruption recovery, expiration and failed refresh checks passed.'
} finally {
    $resolved = [IO.Path]::GetFullPath($fixture)
    if (-not $resolved.StartsWith([IO.Path]::GetTempPath(),[StringComparison]::OrdinalIgnoreCase) -or (Split-Path $resolved -Leaf) -notlike 'si-tool-cache-test-*') { throw 'Unsafe fixture cleanup' }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
