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
if ($source.TrimEnd('\') -ine $destinationPath) {
    # Copy source only; never overwrite local build caches or delete destination files.
    New-Item -ItemType Directory -Force -Path $destinationPath | Out-Null
    & robocopy $source $destinationPath /E /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /XD .git .dart_tool build dist ephemeral .plugin_symlinks /XF .flutter-plugins-dependencies
    if ($LASTEXITCODE -ge 8) { throw "Source sync failed: robocopy exit $LASTEXITCODE" }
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


