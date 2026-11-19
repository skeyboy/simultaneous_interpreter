function Get-SiLanAddress {
    $candidates = @(Get-NetIPConfiguration | Where-Object {
        $_.NetAdapter.Status -eq 'Up' -and $_.IPv4DefaultGateway -and $_.IPv4Address
    } | ForEach-Object {
        $configuration = $_
        $metric = (Get-NetIPInterface -InterfaceIndex $_.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue).InterfaceMetric
        foreach ($address in $_.IPv4Address.IPAddress) {
            if ($address -notmatch '^(127\.|169\.254\.|0\.)') {
                [pscustomobject]@{Address=$address;Physical=[bool]$configuration.NetAdapter.HardwareInterface;Metric=[int]$metric;Index=$configuration.InterfaceIndex}
            }
        }
    } | Sort-Object @{Expression='Physical';Descending=$true},Metric,Index)
    if (-not $candidates.Count) { throw 'No usable LAN IPv4 address found. Configure SI_PUBLIC_BASE_URL with a reachable external URL.' }
    return $candidates[0].Address
}
function Resolve-SiPublicBaseUrl {
    param([string]$ConfiguredUrl = $env:SI_PUBLIC_BASE_URL, [string]$ControllerUrl = $env:SI_CONTROLLER_URL, [string]$LanAddress = '')
    if ($ConfiguredUrl) {
        $uri = $null
        if (-not [Uri]::TryCreate($ConfiguredUrl,[UriKind]::Absolute,[ref]$uri) -or $uri.Scheme -notin 'http','https' -or $uri.UserInfo -or $uri.Query -or $uri.Fragment -or $uri.IsLoopback) {
            throw 'Public base URL must be a non-loopback HTTP(S) URL without credentials, query or fragment.'
        }
        return $uri.AbsoluteUri.TrimEnd('/') + '/'
    }
    if (-not $ControllerUrl) { $ControllerUrl = 'http://localhost:18080/' }
    if (-not $LanAddress) { $LanAddress = Get-SiLanAddress }
    $parsed = [Net.IPAddress]::Parse($LanAddress)
    if ($parsed.AddressFamily -ne [Net.Sockets.AddressFamily]::InterNetwork -or [Net.IPAddress]::IsLoopback($parsed) -or $LanAddress -match '^(169\.254\.|0\.)') { throw 'Invalid LAN IPv4 address.' }
    $builder = [UriBuilder]::new($ControllerUrl)
    $builder.Host = $LanAddress
    return $builder.Uri.AbsoluteUri.TrimEnd('/') + '/'
}
function ConvertTo-SiPublicUrl {
    param([string]$Url,[string]$BaseUrl,[string]$ControllerUrl = $env:SI_CONTROLLER_URL)
    # Preserve job/filename URL encoding. Support an external reverse-proxy prefix.
    $uri = [Uri]$Url
    $path = $uri.AbsolutePath.TrimStart('/')
    $publicUri = [Uri]$BaseUrl
    $publicPrefix = $publicUri.AbsolutePath.Trim('/')
    if ($publicPrefix -and $uri.Authority -eq $publicUri.Authority -and $path.StartsWith($publicPrefix + '/')) {
        $path = $path.Substring($publicPrefix.Length+1)
    } elseif ($ControllerUrl) {
        $prefix = ([Uri]$ControllerUrl).AbsolutePath.Trim('/')
        if ($prefix -and $path.StartsWith($prefix + '/')) { $path = $path.Substring($prefix.Length+1) }
    }
    return $BaseUrl.TrimEnd('/') + '/' + $path
}
