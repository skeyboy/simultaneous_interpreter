# Local administration helper; credentials are read from the restricted install
# directory and never written to command-line arguments or console output.
function Invoke-SiJenkins {
    param([string]$Path = 'api/json', [ValidateSet('Get','Post')][string]$Method = 'Get', [hashtable]$Body = @{}, [string]$InstallRoot = 'C:\si-jenkins')
    $ErrorActionPreference = 'Stop'
    $config = Get-Content "$InstallRoot/installation.json" -Raw | ConvertFrom-Json
    $login = Get-Content "$InstallRoot/private/bootstrap.json" -Raw | ConvertFrom-Json
    $auth = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("$($login.username):$($login.password)"))
    $headers = @{Authorization="Basic $auth"}
    $session = [Microsoft.PowerShell.Commands.WebRequestSession]::new()
    if ($Method -eq 'Post') {
        $crumb = Invoke-RestMethod "$($config.url)crumbIssuer/api/json" -Headers $headers -WebSession $session
        $headers[$crumb.crumbRequestField] = $crumb.crumb
        return Invoke-RestMethod "$($config.url)$Path" -Method Post -Headers $headers -WebSession $session -Body $Body -PreserveAuthorizationOnRedirect
    }
    return Invoke-RestMethod "$($config.url)$Path" -Headers $headers -WebSession $session
}
