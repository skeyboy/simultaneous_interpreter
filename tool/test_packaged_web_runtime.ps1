[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Bundle, [string]$OutputDirectory='',
      [ValidateRange(10,120)][int]$StartupTimeoutSeconds=60,
      [ValidateRange(0,65515)][int]$InitialPort=0,
      [ValidateRange(15,120)][int]$ShutdownTimeoutSeconds=15)
$ErrorActionPreference='Stop'
$Bundle=(Resolve-Path -LiteralPath $Bundle).ProviderPath
$modeInfo=Get-Content -LiteralPath (Join-Path $Bundle 'app-build.json') -Raw | ConvertFrom-Json
$mode=$modeInfo.buildMode
if($mode -notin @('debug','release')){throw 'Unknown application build mode'}
$webManifest=Get-Content -LiteralPath (Join-Path $Bundle "data/flutter_assets/assets/web/$mode/web-build.json") -Raw | ConvertFrom-Json
if($webManifest.appMode -ne $mode){throw 'Application and Web build mode differ'}
$runtimeProfile=$webManifest.runtimeProfile
if(-not $OutputDirectory){$OutputDirectory=Join-Path ([IO.Path]::GetTempPath()) ('si-packaged-web-'+[Guid]::NewGuid().ToString('N'))}
$OutputDirectory=[IO.Path]::GetFullPath($OutputDirectory)
if(Test-Path -LiteralPath $OutputDirectory){throw 'Use a new isolated test directory.'}
New-Item -ItemType Directory -Path $OutputDirectory | Out-Null
$testBundle=Join-Path $OutputDirectory 'bundle'
Copy-Item -LiteralPath $Bundle -Destination $testBundle -Recurse
$identity='web-test-'+[Guid]::NewGuid().ToString('N')
[IO.File]::WriteAllText((Join-Path $testBundle 'runtime-profile.txt'),$identity)
# Isolate WebView user-data as well as native single-instance/port state.
# Otherwise an already-running developer build can lock the same WebView folder.
if ($webManifest.packageFormat -ne 'zip-v1') {
    $webManifest.runtimeProfile=$identity
    $runtimeProfile=$identity
    $webManifest | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $testBundle "data/flutter_assets/assets/web/$mode/web-build.json") -Encoding utf8
}
$originalLocalAppData=$env:LOCALAPPDATA
$env:LOCALAPPDATA=Join-Path $OutputDirectory 'userdata'
$record=Join-Path $env:LOCALAPPDATA "SimultaneousInterpreter/runtime/$mode/$runtimeProfile/web-server.json"
$seededPort=0
if($InitialPort){
    . (Join-Path $PSScriptRoot 'windows/runtime_test_port.ps1')
    $seededPort=Initialize-PackageRuntimeTestPort -LocalAppData $env:LOCALAPPDATA -BuildMode $mode -Profile $runtimeProfile -InitialPort $InitialPort
}
$script:runningApp=$null
$blocker=$null
Add-Type -AssemblyName System.Net.Http
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class SIWebRuntimeTestNative {
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hwnd,uint message,IntPtr wparam,IntPtr lparam);
 private delegate bool EnumCallback(IntPtr hwnd,IntPtr parameter);
 [DllImport("user32.dll")] private static extern bool EnumWindows(EnumCallback callback,IntPtr parameter);
 [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr hwnd,out uint processId);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] private static extern int GetClassName(IntPtr hwnd,StringBuilder name,int size);
 public static IntPtr FindMainWindow(uint processId){
   IntPtr found=IntPtr.Zero;
   EnumWindows((hwnd,parameter)=>{uint owner;GetWindowThreadProcessId(hwnd,out owner);var name=new StringBuilder(128);GetClassName(hwnd,name,128);
     if(owner==processId && name.ToString()=="FLUTTER_RUNNER_WIN32_WINDOW"){found=hwnd;return false;}return true;
   },IntPtr.Zero);return found;
 }
}
'@
$handler=[Net.Http.HttpClientHandler]::new();$handler.UseProxy=$false;$handler.UseCookies=$false
$script:client=[Net.Http.HttpClient]::new($handler);$script:client.Timeout=[TimeSpan]::FromSeconds(1)
$script:client.DefaultRequestHeaders.Accept.ParseAdd('text/html')
function Start-TestApp([string]$Name){
    $script:runningApp=Start-Process -FilePath (Join-Path $testBundle 'simultaneous_interpreter.exe') -WorkingDirectory $testBundle -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $OutputDirectory "$Name.stdout.log") -RedirectStandardError (Join-Path $OutputDirectory "$Name.stderr.log")
    $deadline=[DateTime]::UtcNow.AddSeconds($StartupTimeoutSeconds)
    $lastStatus='not requested';$lastError='';$lastPort=0
    while([DateTime]::UtcNow -lt $deadline){
        $script:runningApp.Refresh()
        if($script:runningApp.HasExited){throw "Application exited during $Name"}
        $script:appWindow=[SIWebRuntimeTestNative]::FindMainWindow($script:runningApp.Id)
        if((Test-Path -LiteralPath $record) -and $script:appWindow -ne [IntPtr]::Zero){
            $port=(Get-Content -LiteralPath $record -Raw | ConvertFrom-Json).lastSuccessfulPort
            $lastPort=$port
            try{
                $response=$script:client.GetAsync("http://localhost:$port/interpreter").GetAwaiter().GetResult()
                $status=[int]$response.StatusCode;$lastStatus=$status;$response.Dispose();if($status -eq 403){return [int]$port}
            }catch{$lastError=$_.Exception.GetBaseException().Message}
        }
        Start-Sleep -Milliseconds 150
    }
    throw "Packaged Web service did not become ready during $Name (PID=$($script:runningApp.Id), HWND=$script:appWindow, record=$(Test-Path -LiteralPath $record), port=$lastPort, HTTP=$lastStatus, error=$lastError)"
}
function Stop-TestApp {
    $script:runningApp.Refresh()
    if(-not $script:runningApp.HasExited){
        if(-not [SIWebRuntimeTestNative]::PostMessage($script:appWindow,0x8047,[IntPtr]::Zero,[IntPtr]::Zero)){throw 'Cannot request application exit'}
        if(-not $script:runningApp.WaitForExit($ShutdownTimeoutSeconds*1000)){throw 'Application did not stop its runtime'}
    }
    if($script:runningApp.ExitCode -ne 0){throw 'Application exited with an error'}
    $script:runningApp.Dispose();$script:runningApp=$null
}
try{
    $first=Start-TestApp 'first';Stop-TestApp
    $extracted=$null
    if ($webManifest.packageFormat -eq 'zip-v1') {
        $cacheRoot=Join-Path $env:LOCALAPPDATA "SimultaneousInterpreter/web/$mode"
        $directories=@(Get-ChildItem -LiteralPath $cacheRoot -Directory -Recurse | Where-Object { $_.Name -eq 'content' -and (Test-Path (Join-Path $_.FullName 'web-build.json')) })
        if($directories.Count -ne 1){throw 'Expected one versioned extraction directory'}
        $extracted=$directories[0].FullName
        if((Get-Content (Join-Path $extracted 'web-build.json') -Raw | ConvertFrom-Json).resourceSha256 -ne $webManifest.resourceSha256){throw 'Extracted resource identity differs'}
        # Corrupt only this stopped test copy's cache. Restart must repair it.
        [IO.File]::WriteAllText((Join-Path $extracted 'obsolete.js'),'old cache')
        [IO.File]::AppendAllText((Join-Path $extracted 'index.html'),'<!-- bad cache -->')
    }
    if($InitialPort -and ($first -lt $InitialPort -or $first -ge $InitialPort+20)){throw 'Runtime test escaped its architecture port range'}
    $second=Start-TestApp 'reuse';Stop-TestApp
    if($extracted){
        if(Test-Path (Join-Path $extracted 'obsolete.js')){throw 'Corrupt extracted cache was reused'}
        & node (Join-Path $PSScriptRoot 'web_assets.cjs') verify --mode $mode --artifact $extracted
        if($LASTEXITCODE -ne 0){throw 'Repaired extraction failed verification'}
    }
    if($first -ne $second){throw "Saved port was not reused: $first -> $second"}
    $blocker=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$second)
    $blocker.Server.ExclusiveAddressUse=$true
    $blocker.Start()
    $third=Start-TestApp 'conflict';Stop-TestApp
    if($third -le $second){throw 'Occupied port was not incremented'}
    @{passed=$true;buildMode=$mode;webMode=$webManifest.viteMode;initialPort=$seededPort;firstPort=$first;reusedPort=$second;conflictPort=$third;anonymousHtmlStatus=403;zipExtractionVerified=($null -ne $extracted);extractedDirectory=$extracted;damagedExtractionRepaired=($null -ne $extracted)} |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $OutputDirectory 'report.json') -Encoding utf8
    Get-Content -LiteralPath (Join-Path $OutputDirectory 'report.json')
    Write-Output "Report: $OutputDirectory"
}finally{
    if($script:runningApp){$script:runningApp.Refresh();if(-not $script:runningApp.HasExited){Stop-Process -Id $script:runningApp.Id -ErrorAction SilentlyContinue};$script:runningApp.Dispose()}
    if($blocker){$blocker.Stop()}
    $script:client.Dispose()
    $env:LOCALAPPDATA=$originalLocalAppData
}
