[CmdletBinding()]
param(
    [string]$Destination = 'C:\si',
    [switch]$SkipDevPage
)
$ErrorActionPreference = 'Stop'

# Prepare and run in the same local workspace. Never run Flutter on the share.
& (Join-Path $PSScriptRoot 'prepare_windows_debug.ps1') -Destination $Destination
$localWorkspace = [IO.Path]::GetFullPath($Destination)
Push-Location (Join-Path $localWorkspace 'apps/desktop')
try {
    $flutterArguments = @('run', '-d', 'windows', '--no-pub')
    if ($SkipDevPage) { $flutterArguments += '--dart-define=SKIP_DEV_PAGE=true' }
    & flutter @flutterArguments
    if ($LASTEXITCODE -ne 0) { throw "Flutter launch failed: $LASTEXITCODE" }
} finally { Pop-Location }
