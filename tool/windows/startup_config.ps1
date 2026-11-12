function Get-WindowsStartupUrl([string]$StartupUrl) {
    $address = $StartupUrl.Trim()
    if (-not $address) { return $null }
    $uri = $null
    if (-not [Uri]::TryCreate($address, [UriKind]::Absolute, [ref]$uri) -or
        $uri.Scheme -notin @('http', 'https') -or -not $uri.Host -or
        $uri.UserInfo -or $address -match '\s' -or $uri.Port -lt 1) {
        throw 'StartupUrl must be a complete HTTP/HTTPS URL without credentials, with a valid host and port.'
    }
    return $address
}

function Write-WindowsStartupConfig([string]$Bundle, [string]$StartupUrl) {
    $address = Get-WindowsStartupUrl $StartupUrl
    $json = @{ url = $address } | ConvertTo-Json
    [IO.File]::WriteAllText((Join-Path $Bundle 'startup.json'), $json, [Text.UTF8Encoding]::new($false))
}
