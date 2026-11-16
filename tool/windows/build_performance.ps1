# Shared by both local packaging entry points; compatible with PowerShell 5.1.
function Add-PackageTiming($Phases, $Watch, [string]$Name) {
    $seconds = [Math]::Round($Watch.Elapsed.TotalSeconds, 3)
    $Phases.Add([pscustomobject]@{ name=$Name; seconds=$seconds })
    Write-Host "[timing] ${Name}: ${seconds}s"
    $Watch.Restart()
}

function Get-CachedWebViewBootstrapper {
    param([switch]$Refresh, [string]$CacheDirectory = '')
    $directory = if ($CacheDirectory) { $CacheDirectory } else { Join-Path $env:LOCALAPPDATA 'SimultaneousInterpreter/build-cache/tools' }
    New-Item -ItemType Directory -Force $directory | Out-Null
    $lock = [IO.File]::Open((Join-Path $directory 'webview.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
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
