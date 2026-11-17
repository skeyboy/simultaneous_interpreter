# Shared by both local packaging entry points; compatible with PowerShell 5.1.
function Open-PackageToolCacheLock {
    param([string]$Path, [ValidateRange(0,60)][int]$WaitSeconds = 10)
    $deadline = [DateTime]::UtcNow.AddSeconds($WaitSeconds)
    while ($true) {
        try { return [IO.File]::Open($Path, 'OpenOrCreate', 'ReadWrite', 'None') }
        catch [IO.IOException] {
            $cause = $_.Exception
            while ($cause.InnerException) { $cause = $cause.InnerException }
            if (($cause.HResult -band 0xffff) -notin @(32,33)) { throw }
            if ([DateTime]::UtcNow -ge $deadline) { throw "Packaging tool cache is busy: $Path. Retry after the other task completes." }
            Start-Sleep -Milliseconds 100
        }
    }
}

function Add-PackageTiming($Phases, $Watch, [string]$Name) {
    $seconds = [Math]::Round($Watch.Elapsed.TotalSeconds, 3)
    $Phases.Add([pscustomobject]@{ name=$Name; seconds=$seconds })
    Write-Host "[timing] ${Name}: ${seconds}s"
    $Watch.Restart()
}

function Get-CachedWebViewBootstrapper {
    param([switch]$Refresh, [string]$CacheDirectory = '', [ValidateRange(0,60)][int]$LockWaitSeconds = 10)
    $directory = if ($CacheDirectory) { $CacheDirectory } else { Join-Path $env:LOCALAPPDATA 'SimultaneousInterpreter/build-cache/tools' }
    New-Item -ItemType Directory -Force $directory | Out-Null
    $lock = Open-PackageToolCacheLock -Path (Join-Path $directory 'webview.lock') -WaitSeconds $LockWaitSeconds
    try {
        $target = Join-Path $directory 'MicrosoftEdgeWebview2Setup.exe'
        $valid = $false
        if (Test-Path -LiteralPath $target) {
            $signature = Get-AuthenticodeSignature -FilePath $target
            $valid = $signature.Status -eq 'Valid' -and $signature.SignerCertificate.Subject -match 'O=Microsoft Corporation'
        }
        if ($valid -and -not $Refresh -and (Get-Item -LiteralPath $target).LastWriteTimeUtc -gt [DateTime]::UtcNow.AddDays(-7)) {
            Write-Host 'WebView2 bootstrapper cache HIT (Microsoft signature verified)'
            return $target
        }
        $temporary = Join-Path $directory ([Guid]::NewGuid().ToString('N') + '.exe')
        try {
            Invoke-WebRequest -Uri 'https://go.microsoft.com/fwlink/p/?LinkId=2124703' -OutFile $temporary -UseBasicParsing -TimeoutSec 60
            $signature = Get-AuthenticodeSignature -FilePath $temporary
            if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
                throw 'WebView2 bootstrapper does not have a valid Microsoft signature.'
            }
            Move-Item -LiteralPath $temporary -Destination $target -Force
        } finally {
            if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
        }
        return $target
    } finally { $lock.Dispose() }
}
