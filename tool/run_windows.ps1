[CmdletBinding()]
param(
    [string]$Destination = 'C:\si',
    [switch]$SkipDevPage,
    [switch]$BuildWeb,
    [switch]$Demo,
    [string]$WebBranch = '',
    [string]$WebCommit = '',
    [string]$WebMode = ''
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
if ($Demo -and ($BuildWeb -or $WebBranch -or $WebCommit -or $WebMode)) {
    throw 'Demo cannot be combined with business Web build inputs.'
}
if (-not $Demo -and ($BuildWeb -or $WebBranch -or $WebCommit -or $WebMode -or -not (Test-Path -LiteralPath (Join-Path $root 'apps/desktop/assets/web/debug/web-build.json')))) {
    & (Join-Path $PSScriptRoot 'build_web.ps1') -Mode debug -WebBranch $WebBranch -WebCommit $WebCommit -WebMode $WebMode
}

# Prepare and run in the same local workspace. Never run Flutter on the share.
& (Join-Path $PSScriptRoot 'prepare_windows_debug.ps1') -Destination $Destination
$localWorkspace = [IO.Path]::GetFullPath($Destination)
# prepare_windows_debug also synchronizes the verified business bundle.
Push-Location (Join-Path $localWorkspace 'apps/desktop')
try {
    $flutterArguments = @('run', '-d', 'windows', '--no-pub')
    if ($SkipDevPage) { $flutterArguments += '--dart-define=SKIP_DEV_PAGE=true' }
    if ($Demo) { $flutterArguments += '--dart-define=USE_BUNDLED_DEMO=true' }
    & flutter @flutterArguments
    if ($LASTEXITCODE -ne 0) { throw "Flutter launch failed: $LASTEXITCODE" }
} finally { Pop-Location }
