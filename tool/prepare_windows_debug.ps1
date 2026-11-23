[CmdletBinding()]
param([string]$Destination = 'C:\si')
$ErrorActionPreference = 'Stop'
$source = (Resolve-Path (Join-Path $PSScriptRoot '..')).ProviderPath
$destinationPath = [IO.Path]::GetFullPath($Destination).TrimEnd('\')
if ($destinationPath -notmatch '^[A-Za-z]:\\' -or $destinationPath.Length -gt 40) {
    throw 'Use a short local Windows directory, for example C:\si.'
}
if ([IO.DriveInfo]::new($destinationPath.Substring(0, 3)).DriveType -eq [IO.DriveType]::Network) {
    throw 'The destination is a network drive. Use a local directory such as C:\si; Flutter plugin symlinks cannot be created on the share.'
}
if (-not (Test-Path (Join-Path $source 'apps/desktop/pubspec.yaml'))) {
    throw 'The source is not the simultaneous_interpreter workspace.'
}
$lockDirectory = Join-Path $destinationPath 'build/web-locks'
New-Item -ItemType Directory -Force $lockDirectory | Out-Null
$syncLock = [IO.File]::Open((Join-Path $lockDirectory 'desktop.package.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
try {
if ($source.TrimEnd('\') -ine $destinationPath) {
    # Copy source only; never overwrite local build caches or delete destination files.
    New-Item -ItemType Directory -Force -Path $destinationPath | Out-Null
    & robocopy $source $destinationPath /E /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /XD .git .dart_tool build dist ephemeral .plugin_symlinks node_modules (Join-Path $source 'web') (Join-Path $source 'apps/desktop/assets/web/debug') (Join-Path $source 'apps/desktop/assets/web/release') /XF .git .flutter-plugins-dependencies
    if ($LASTEXITCODE -ge 8) { throw "Source sync failed: robocopy exit $LASTEXITCODE" }
    $sourceBranch = & git -c 'safe.directory=*' -C $source branch --show-current
    if ($LASTEXITCODE -ne 0) { throw 'Cannot determine source Git branch.' }
    $sourceCommit = & git -c 'safe.directory=*' -C $source rev-parse HEAD
    if ($LASTEXITCODE -ne 0) { throw 'Cannot determine source Git commit.' }
    @{ appBranch = $sourceBranch; appCommit = $sourceCommit; webRepository = (Join-Path $source 'web/conference-translation-control') } |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $destinationPath 'build-source-context.json') -Encoding utf8
}
$sourceWeb = Join-Path $source 'apps/desktop/assets/web/debug'
if ($source.TrimEnd('\') -ine $destinationPath -and (Test-Path -LiteralPath (Join-Path $sourceWeb 'web-build.json'))) {
    # robocopy excludes generated assets. Replace the entire verified bundle,
    # including removal of obsolete chunks, before the next Flutter build.
    & (Join-Path $destinationPath 'tool/build_web.ps1') -Mode debug -PrebuiltWebDirectory $sourceWeb
} elseif ($source.TrimEnd('\') -ine $destinationPath -and (Test-Path -LiteralPath (Join-Path $destinationPath 'apps/desktop/assets/web/debug/web-build.json'))) {
    Write-Warning 'Source Debug Web bundle is absent; local Web resources were retained. To update business assets, use tool/run_windows.ps1 -BuildWeb with explicit WebBranch/WebMode (or WebCommit). Remote URL debugging does not use this bundle.'
}
$nugetDirectory = Join-Path $env:USERPROFILE 'Documents/developments/nuget'
if (Test-Path (Join-Path $nugetDirectory 'nuget.exe')) {
    $env:PATH = "$nugetDirectory;$env:PATH"
}
if (-not (Get-Command nuget -ErrorAction SilentlyContinue)) {
    throw 'NuGet CLI is required. Install nuget.exe and add its directory to PATH.'
}
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    throw 'Flutter SDK bin must be on PATH.'
}
Push-Location $destinationPath
try {
    $metadata = Join-Path $destinationPath 'apps/desktop/.flutter-plugins-dependencies'
    if (Test-Path -LiteralPath $metadata) {
        (Get-Item -LiteralPath $metadata -Force).Attributes = 'Normal'
    }
    & flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
} finally { Pop-Location }
Write-Host "Windows debug workspace ready: $destinationPath"
Write-Host 'For working breakpoints and hot reload, open windows-local.code-workspace and edit the local files.'
} finally { $syncLock.Dispose() }


