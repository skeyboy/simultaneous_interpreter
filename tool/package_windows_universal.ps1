[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$X64Package,
    [Parameter(Mandatory = $true)][string]$Arm64Package,
    [string]$OutputDirectory = '',
    [string]$IsccPath = '',
    [string]$StartupUrl = '',
    [switch]$ValidateOnly
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/startup_config.ps1')
$StartupUrl = Get-WindowsStartupUrl $StartupUrl
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root 'dist/windows' }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
$stage = Join-Path $env:TEMP ('si-universal-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $stage | Out-Null
Add-Type -AssemblyName System.IO.Compression.FileSystem

function Expand-VerifiedPackage([string]$Package, [string]$Architecture) {
    $packagePath = (Resolve-Path -LiteralPath $Package).ProviderPath
    $destination = Join-Path $stage $Architecture
    $archive = [IO.Compression.ZipFile]::OpenRead($packagePath)
    try {
        # Validate names before extraction, including traversal and Windows ADS paths.
        $prefix = [IO.Path]::GetFullPath($destination).TrimEnd('\') + '\'
        foreach ($entry in $archive.Entries) {
            $entryPath = $entry.FullName.Replace('/', '\')
            $resolved = [IO.Path]::GetFullPath((Join-Path $destination $entryPath))
            if ($entryPath.Contains(':') -or -not $resolved.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
                throw "Unsafe ZIP entry: $($entry.FullName)"
            }
        }
    } finally { $archive.Dispose() }
    Expand-Archive -LiteralPath $packagePath -DestinationPath $destination
    $folders = @(Get-ChildItem -LiteralPath $destination)
    if ($folders.Count -ne 1 -or -not $folders[0].PSIsContainer -or
        $folders[0].Name -notmatch "^simultaneous-interpreter-(\d+\.\d+\.\d+)\+(\d+)-windows-$Architecture`$") {
        throw "Expected one $Architecture portable-package directory in $packagePath."
    }
    $version = $Matches[1]
    $buildNumber = $Matches[2]
    $bundle = $folders[0].FullName
    foreach ($required in @('simultaneous_interpreter.exe', 'flutter_windows.dll', 'flutter_inappwebview_windows_plugin.dll', 'WebView2Loader.dll', 'msvcp140.dll', 'vcruntime140.dll', 'data/app.so', 'data/icudtl.dat', 'data/flutter_assets')) {
        if (-not (Test-Path -LiteralPath (Join-Path $bundle $required))) { throw "Missing $Architecture file: $required" }
    }
    if ($Architecture -eq 'x64' -and -not (Test-Path -LiteralPath (Join-Path $bundle 'vcruntime140_1.dll'))) {
        throw 'Missing x64 VC runtime: vcruntime140_1.dll'
    }
    $exe = Join-Path $bundle 'simultaneous_interpreter.exe'
    if ([Diagnostics.FileVersionInfo]::GetVersionInfo($exe).ProductVersion -ne "$version+$buildNumber") {
        throw "Executable version does not match the $Architecture package name."
    }
    $expectedMachine = if ($Architecture -eq 'arm64') { 0xAA64 } else { 0x8664 }
    $binaries = @(Get-ChildItem -LiteralPath $bundle -Recurse -File | Where-Object { $_.Extension -in '.exe', '.dll' })
    foreach ($binary in $binaries) {
        $stream = [IO.File]::OpenRead($binary.FullName)
        $reader = [IO.BinaryReader]::new($stream)
        try {
            $stream.Position = 0x3C
            $stream.Position = $reader.ReadInt32()
            if ($reader.ReadUInt32() -ne 0x4550 -or $reader.ReadUInt16() -ne $expectedMachine) {
                throw "Architecture mismatch: expected $Architecture in $($binary.FullName)"
            }
        } finally { $reader.Dispose() }
    }
    $aot = [IO.File]::ReadAllBytes((Join-Path $bundle 'data/app.so'))
    $expectedElfMachine = if ($Architecture -eq 'arm64') { 183 } else { 62 }
    if ($aot.Length -lt 20 -or [BitConverter]::ToUInt32($aot, 0) -ne 0x464C457F -or
        $aot[4] -ne 2 -or $aot[5] -ne 1 -or [BitConverter]::ToUInt16($aot, 18) -ne $expectedElfMachine) {
        throw "AOT snapshot architecture mismatch: expected $Architecture."
    }
    return [pscustomobject]@{
        Version = $version; BuildNumber = $buildNumber; Architecture = $Architecture
        Bundle = $bundle; BinaryCount = $binaries.Count; Package = $packagePath
        SHA256 = (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash.ToLowerInvariant()
    }
}

$x64 = Expand-VerifiedPackage $X64Package 'x64'
$arm64 = Expand-VerifiedPackage $Arm64Package 'arm64'
if ($x64.Version -ne $arm64.Version -or $x64.BuildNumber -ne $arm64.BuildNumber) {
    throw 'Both architectures must have the same application version and build number.'
}
Write-WindowsStartupConfig $x64.Bundle $StartupUrl
Write-WindowsStartupConfig $arm64.Bundle $StartupUrl
$packageName = "simultaneous-interpreter-$($x64.Version)+$($x64.BuildNumber)-windows-universal"
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
@{ Packages = @($x64, $arm64); StartupUrl = $StartupUrl; Selection = @{ x64 = 'bin/x64'; arm64 = 'bin/arm64' } } |
    ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.inputs.json") -Encoding utf8
if ($ValidateOnly) {
    Write-Host "Both payloads verified. Staging: $stage (installer compilation skipped)."
    return
}

if (-not $IsccPath) {
    $compiler = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($compiler) { $IsccPath = $compiler.Source }
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if (-not $IsccPath -and $base) {
            foreach ($folder in @('Inno Setup 7', 'Inno Setup 6')) {
                $candidate = Join-Path $base "$folder/ISCC.exe"
                if (-not $IsccPath -and (Test-Path -LiteralPath $candidate)) { $IsccPath = $candidate }
            }
        }
    }
}
if (-not $IsccPath -or -not (Test-Path -LiteralPath $IsccPath)) {
    throw 'Payloads verified. Install Inno Setup 6.3+ or pass -IsccPath to compile the universal installer.'
}
$bootstrapper = Join-Path $stage 'MicrosoftEdgeWebview2Setup.exe'
Invoke-WebRequest -Uri 'https://go.microsoft.com/fwlink/p/?LinkId=2124703' -OutFile $bootstrapper -UseBasicParsing
$signature = Get-AuthenticodeSignature -FilePath $bootstrapper
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
    throw 'WebView2 bootstrapper does not have a valid Microsoft signature.'
}
$arguments = @(
    "/DAppVersion=$($x64.Version)", "/DBuildNumber=$($x64.BuildNumber)", '/DTargetArchitecture=universal',
    "/DX64SourceDir=$($x64.Bundle)", "/DArm64SourceDir=$($arm64.Bundle)",
    "/DOutputDir=$OutputDirectory", "/DPackageName=$packageName", "/DWebViewBootstrapper=$bootstrapper",
    (Join-Path $PSScriptRoot 'windows/installer.iss')
)
& $IsccPath @arguments
if ($LASTEXITCODE -ne 0) { throw 'Universal installer compilation failed.' }
$installer = Join-Path $OutputDirectory "$packageName-setup.exe"
if (-not (Test-Path -LiteralPath $installer)) { throw 'Universal installer output is missing.' }
$hash = (Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  $([IO.Path]::GetFileName($installer))" |
    Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.sha256") -Encoding ascii
Write-Host "Universal Windows installer: $installer"
