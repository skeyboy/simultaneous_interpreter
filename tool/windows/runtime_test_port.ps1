function Initialize-PackageRuntimeTestPort {
    param(
        [Parameter(Mandatory=$true)][string]$LocalAppData,
        [ValidateSet('debug','release')][string]$BuildMode,
        [Parameter(Mandatory=$true)][ValidatePattern('^[a-zA-Z0-9_-]{1,80}$')][string]$Profile,
        [ValidateRange(1024,65515)][int]$InitialPort
    )
    # Each architecture gets its own range. Probe before seeding the normal
    # application port store; production bundles are never modified.
    $selected=0
    for($candidate=$InitialPort;$candidate -lt $InitialPort+20;$candidate++) {
        $listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$candidate)
        $listener.Server.ExclusiveAddressUse=$true
        try { $listener.Start();$selected=$candidate;break } catch [Net.Sockets.SocketException] { }
        finally { $listener.Stop() }
    }
    if(-not $selected){throw "No free runtime-test port in $InitialPort..$($InitialPort+19)."}
    $directory=Join-Path $LocalAppData "SimultaneousInterpreter/runtime/$BuildMode/$Profile"
    New-Item -ItemType Directory -Force $directory|Out-Null
    @{schemaVersion=1;host='localhost';lastSuccessfulPort=$selected;updatedAtUtc=[DateTime]::UtcNow.ToString('o')}|
        ConvertTo-Json|Set-Content (Join-Path $directory 'web-server.json') -Encoding utf8
    return $selected
}
