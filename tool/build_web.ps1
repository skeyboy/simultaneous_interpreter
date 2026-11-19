[CmdletBinding()]
param(
    [ValidateSet('debug','release')][string]$Mode = 'release',
    [string]$WebBranch = '', [string]$WebCommit = '', [string]$WebMode = '',
    [string]$AppBranch = '', [string]$SourceRepository = '',
    [string]$NpmScript = '',
    [string]$ArtifactDirectory = '', [string]$PrebuiltWebDirectory = '',
    [string]$CacheDirectory = '', [string]$TimingsPath = '',
    [switch]$DisableCache, [switch]$Offline
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$locks = Join-Path $root 'build/web-locks'
New-Item -ItemType Directory -Force -Path $locks | Out-Null
$lock = [IO.File]::Open((Join-Path $locks "$Mode.assets.lock"), 'OpenOrCreate', 'ReadWrite', 'None')
try {
    if ($PrebuiltWebDirectory) {
        if ($WebBranch -or $WebCommit -or $WebMode -or $SourceRepository -or $NpmScript) { throw 'PrebuiltWebDirectory cannot be combined with Web source options.' }
        $arguments = @('install','--mode',$Mode,'--artifact',[IO.Path]::GetFullPath($PrebuiltWebDirectory))
    } else {
        if (-not $ArtifactDirectory) { $ArtifactDirectory = Join-Path $root ("build/web-artifacts/$Mode/" + [Guid]::NewGuid().ToString('N')) }
        $arguments = @('build','--mode',$Mode,'--artifact',[IO.Path]::GetFullPath($ArtifactDirectory))
        foreach ($item in @(@('--branch',$WebBranch),@('--commit',$WebCommit),@('--vite-mode',$WebMode),@('--app-branch',$AppBranch),@('--repository',$SourceRepository),@('--npm-script',$NpmScript))) {
            if ($item[1]) { $arguments += $item }
        }
    }
    if ($CacheDirectory) {
        $cachePath = [IO.Path]::GetFullPath($CacheDirectory)
        if ($cachePath.StartsWith('\\') -or [IO.DriveInfo]::new([IO.Path]::GetPathRoot($cachePath)).DriveType -eq [IO.DriveType]::Network) { throw 'Use a local Web cache directory.' }
        $arguments += @('--cache-directory', $cachePath)
    }
    if ($TimingsPath) { $arguments += @('--timings', [IO.Path]::GetFullPath($TimingsPath)) }
    if ($DisableCache) { $arguments += @('--no-cache', 'true') }
    if ($Offline) { $arguments += @('--offline', 'true') }
    & node (Join-Path $PSScriptRoot 'web_assets.cjs') @arguments
    if ($LASTEXITCODE -ne 0) { throw 'Web resource build/install failed.' }
} finally { $lock.Dispose() }
