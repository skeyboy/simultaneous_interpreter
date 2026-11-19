$ErrorActionPreference='Stop'
. "$PSScriptRoot/windows/runtime_test_port.ps1"
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('si-runtime-port-'+[Guid]::NewGuid().ToString('N'))
$blocker=$null
try {
    for($attempt=0;$attempt -lt 10;$attempt++) {
        $candidate=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,0)
        $candidate.Server.ExclusiveAddressUse=$true
        $candidate.Start()
        $occupied=([Net.IPEndPoint]$candidate.LocalEndpoint).Port
        if($occupied -le 65515){$blocker=$candidate;break}
        $candidate.Stop()
    }
    if(-not $blocker){throw 'No suitable ephemeral port available for the port-range test.'}
    $selected=Initialize-PackageRuntimeTestPort -LocalAppData $fixture -BuildMode release -Profile 'isolated-test' -InitialPort $occupied
    if($selected -le $occupied -or $selected -ge $occupied+20){throw 'Port selection did not avoid the occupied port within its range.'}
    $record=Get-Content "$fixture/SimultaneousInterpreter/runtime/release/isolated-test/web-server.json" -Raw|ConvertFrom-Json
    if($record.schemaVersion -ne 1 -or $record.host -ne 'localhost' -or $record.lastSuccessfulPort -ne $selected){throw 'Port record is incompatible with application PortStore.'}
    Write-Host 'Runtime test port: occupied-port fallback and isolated PortStore seed passed.'
} finally {
    if($blocker){$blocker.Stop()}
    if(Test-Path $fixture){
        $resolved=[IO.Path]::GetFullPath($fixture)
        if(-not $resolved.StartsWith([IO.Path]::GetFullPath([IO.Path]::GetTempPath()),[StringComparison]::OrdinalIgnoreCase)){throw 'Unsafe fixture path'}
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
