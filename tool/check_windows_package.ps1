[CmdletBinding()]
param(
    [string]$Workspace = '',
    [ValidateSet('web','build','universal')][string]$Operation = 'build',
    [ValidateSet('x64','arm64','universal')][string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }),
    [ValidateSet('debug','release')][string]$BuildMode = 'release',
    [string]$OutputDirectory = '', [string]$StageRoot = '', [string]$IsccPath = '',
    [string]$PrebuiltWebDirectory = '', [string]$ReportPath = '', [string[]]$InputPackages = @(),
    [string]$ReleaseVersion = '', [int]$BuildNumber = 0,
    [switch]$SkipBuild, [switch]$SkipInstaller, [switch]$BuildOnly,
    [switch]$RepairDependencies, [switch]$ExportCiPaths
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/package_preflight.ps1')
if (-not $Workspace) { $Workspace = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath }
$arguments = @{} + $PSBoundParameters
$null = $arguments.Remove('ExportCiPaths')
$arguments.Workspace = $Workspace
$arguments.Operation = $Operation
$arguments.Architecture = $Architecture
$arguments.BuildMode = $BuildMode
$report = Invoke-WindowsPackagePreflight @arguments
if ($ExportCiPaths -and $env:GITHUB_PATH) {
    foreach ($tool in @($report.IsccPath, $report.NugetPath)) {
        if ($tool) { Split-Path $tool -Parent | Out-File -FilePath $env:GITHUB_PATH -Append -Encoding utf8 }
    }
}
Write-Host "Packaging preflight passed. Report: $($report.reportPath)"
