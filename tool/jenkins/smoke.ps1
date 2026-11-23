[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Package,[Parameter(Mandatory=$true)][string]$Directory,[Parameter(Mandatory=$true)][string]$WebCommit,[Parameter(Mandatory=$true)][string]$BuildMode,[ValidateRange(0,65515)][int]$InitialPort=0)
$ErrorActionPreference = 'Stop'
if (Test-Path $Directory) { throw 'Smoke test requires a new directory.' }
New-Item -ItemType Directory $Directory | Out-Null
Expand-Archive -LiteralPath $Package -DestinationPath $Directory
$bundle = @(Get-ChildItem $Directory -Directory)
if ($bundle.Count -ne 1) { throw 'Expected one portable bundle.' }
$bundle = $bundle[0].FullName
$manifestPath = "$bundle/data/flutter_assets/assets/web/$BuildMode/web-build.json"
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json
if ($manifest.webCommit -ne $WebCommit -or $manifest.appMode -ne $BuildMode) { throw 'Smoke input identity mismatch.' }
$startup = Get-Content "$bundle/startup.json" -Raw | ConvertFrom-Json
if ($startup.url) { throw 'Packaged application uses an external startup URL.' }
# Isolate only the test copy's storage and single-instance identity. All Web
# resource bytes and the executable remain identical to the archived package.
$profile = 'ci-' + [Guid]::NewGuid().ToString('N')
$webProfile = $manifest.runtimeProfile
if ($manifest.packageFormat -ne 'zip-v1') {
    $manifest.runtimeProfile = $profile
    $webProfile = $profile
    $manifest | ConvertTo-Json -Depth 12 | Set-Content $manifestPath -Encoding utf8
}
[IO.File]::WriteAllText("$bundle/runtime-profile.txt",$profile)
$originalLocalAppData=$env:LOCALAPPDATA
$env:LOCALAPPDATA=Join-Path $Directory 'userdata'
$process=$null
try {
    if($InitialPort){
        . (Join-Path $PSScriptRoot '../windows/runtime_test_port.ps1')
        $null=Initialize-PackageRuntimeTestPort -LocalAppData $env:LOCALAPPDATA -BuildMode $BuildMode -Profile $webProfile -InitialPort $InitialPort
    }
    $process = Start-Process "$bundle/simultaneous_interpreter.exe" -WorkingDirectory $bundle -WindowStyle Hidden -PassThru
    $ready = $false
    for ($attempt=0; $attempt -lt 45; $attempt++) {
        if ($process.HasExited) { throw 'Packaged application exited before its bundled Web server became ready.' }
        $listeners = @(Get-NetTCPConnection -State Listen -OwningProcess $process.Id -ErrorAction SilentlyContinue | Where-Object LocalAddress -in '127.0.0.1','::1')
        foreach ($listener in $listeners) {
            try {
                $web = Invoke-RestMethod "http://localhost:$($listener.LocalPort)/web-build.json" -TimeoutSec 2
                if ($web.webCommit -eq $WebCommit -and $web.runtimeProfile -eq $webProfile -and $web.appMode -eq $BuildMode) {
                    if($InitialPort -and ($listener.LocalPort -lt $InitialPort -or $listener.LocalPort -ge $InitialPort+20)){throw 'Smoke test escaped its architecture port range.'}
                    $ready = $true; break
                }
            } catch { }
        }
        if ($ready) { break }
        Start-Sleep -Seconds 1
    }
    if (-not $ready) { throw 'Bundled Web server did not expose the expected packaged resource identity.' }
    @{passed=$true;buildMode=$BuildMode;webCommit=$WebCommit;port=$listener.LocalPort;initialPort=$InitialPort;bundledServerVerified=$true;isolatedTestProfile=$true;validationScope='portable executable startup and bundled HTTP resources; not GUI bridge acceptance'} |
        ConvertTo-Json | Set-Content "$Directory/report.json" -Encoding utf8
    Write-Host "Packaged $BuildMode startup and bundled Web resource smoke test passed."
} finally {
    if ($process -and -not $process.HasExited) { Stop-Process -Id $process.Id -ErrorAction SilentlyContinue }
    $env:LOCALAPPDATA=$originalLocalAppData
}
