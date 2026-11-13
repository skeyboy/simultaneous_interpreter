[CmdletBinding()]
param(
    [ValidateSet('x64', 'arm64')]
    [string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' } else { 'x64' }),
    [string]$Workspace = '',
    [string]$OutputDirectory = '',
    [string]$IsccPath = '',
    [string]$StartupUrl = '',
    [string]$ReleaseVersion = '',
    [int]$BuildNumber = 0,
    [switch]$SkipBuild,
    [switch]$PortableOnly
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/startup_config.ps1')
. (Join-Path $PSScriptRoot 'windows/package_version.ps1')
$StartupUrl = Get-WindowsStartupUrl $StartupUrl
if (-not $Workspace) { $Workspace = Join-Path $PSScriptRoot '..' }
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$drive = [IO.Path]::GetPathRoot($root)
if ($root.StartsWith('\\') -or [IO.DriveInfo]::new($drive).DriveType -eq [IO.DriveType]::Network) {
    throw 'Package on a local drive. First run tool/prepare_windows_debug.ps1, then C:\si\tool\package_windows.ps1.'
}
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root 'dist/windows' }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
if (-not $PortableOnly -and -not $IsccPath) {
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
if (-not $PortableOnly -and (-not $IsccPath -or -not (Test-Path -LiteralPath $IsccPath))) {
    throw 'Install Inno Setup 6.3 or newer (https://jrsoftware.org/isdl.php), or pass -IsccPath.'
}
$identity = Resolve-WindowsPackageVersion -Workspace $root -ReleaseVersion $ReleaseVersion -BuildNumber $BuildNumber
$version = $identity.Version
$buildNumber = $identity.BuildNumber
Write-Host "Packaging version: $($identity.FullVersion)"
$packageName = "simultaneous-interpreter-$version+$buildNumber-windows-$Architecture"
$release = Join-Path $root "apps/desktop/build/windows/$Architecture/runner/Release"
$nugetDirectory = Join-Path $env:USERPROFILE 'Documents/developments/nuget'
if (Test-Path (Join-Path $nugetDirectory 'nuget.exe')) { $env:PATH = "$nugetDirectory;$env:PATH" }

if (-not $SkipBuild) {
    # Flutter selects the target from the Dart SDK ABI; it has no Windows cross-build flag.
    $dartVersion = (& dart --version 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0 -or $dartVersion -notmatch "windows_$Architecture") {
        throw "Use the Windows $Architecture Flutter/Dart SDK and matching C++ toolchain (native or emulated). Dart reports: $dartVersion"
    }
    Push-Location $root
    try {
        & flutter pub get
        if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
        & dart run tool/generate.dart
        if ($LASTEXITCODE -ne 0) { throw 'Code generation failed.' }
        Push-Location (Join-Path $root 'apps/desktop')
        try {
            & flutter build windows --release --no-pub "--build-name=$version" "--build-number=$buildNumber"
            if ($LASTEXITCODE -ne 0) { throw 'Windows release build failed.' }
        } finally { Pop-Location }
    } finally { Pop-Location }
}
foreach ($required in @('simultaneous_interpreter.exe', 'flutter_windows.dll', 'flutter_inappwebview_windows_plugin.dll', 'WebView2Loader.dll', 'data/app.so', 'data/icudtl.dat', 'data/flutter_assets')) {
    if (-not (Test-Path -LiteralPath (Join-Path $release $required))) { throw "Missing release file: $required. Build $Architecture first." }
}
$binaryVersion = [Diagnostics.FileVersionInfo]::GetVersionInfo((Join-Path $release 'simultaneous_interpreter.exe')).ProductVersion
if ($binaryVersion -ne $identity.FullVersion) {
    throw "Built executable version '$binaryVersion' does not match '$($identity.FullVersion)'. Rebuild, or use -SkipBuild with the exact -ReleaseVersion and -BuildNumber of the existing binary."
}

# Stage in a new directory so old releases cannot leak into the installer.
$stage = Join-Path $root ("build/windows-package/" + [Guid]::NewGuid().ToString('N'))
$bundle = Join-Path $stage $packageName
New-Item -ItemType Directory -Force -Path $bundle, $OutputDirectory | Out-Null
Copy-Item -Path (Join-Path $release '*') -Destination $bundle -Recurse
Write-WindowsStartupConfig $bundle $StartupUrl
@{version = $version; buildNumber = $buildNumber; architecture = $Architecture} |
    ConvertTo-Json | Set-Content -LiteralPath (Join-Path $bundle 'package-version.json') -Encoding utf8

# App-local VC runtime: users need no separate Visual C++ redistributable installation.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$vs = & $vswhere -latest -products '*' -property installationPath
if ($LASTEXITCODE -ne 0 -or -not $vs) { throw 'Visual Studio C++ redistributable files are required.' }
$redist = Join-Path $vs 'VC/Redist/MSVC'
$crt = Get-ChildItem -LiteralPath $redist -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending |
    ForEach-Object { Get-ChildItem -Path (Join-Path $_.FullName "$Architecture/Microsoft.VC*.CRT") -Directory -ErrorAction SilentlyContinue } |
    Select-Object -First 1
if (-not $crt) { throw "Install the Visual Studio $Architecture C++ runtime/toolchain components." }
Get-ChildItem -LiteralPath $crt.FullName -Filter '*.dll' |
    # The ARM64 redist also contains an x64 vcruntime140_1.dll for emulation.
    Where-Object { $Architecture -ne 'arm64' -or $_.Name -ne 'vcruntime140_1.dll' } |
    Copy-Item -Destination $bundle -Force
$requiredRuntime = @('msvcp140.dll', 'vcruntime140.dll')
if ($Architecture -eq 'x64') { $requiredRuntime += 'vcruntime140_1.dll' }
foreach ($required in $requiredRuntime) {
    if (-not (Test-Path -LiteralPath (Join-Path $bundle $required))) { throw "Missing VC runtime: $required" }
}

# Reject mislabeled or mixed-architecture bundles, including with -SkipBuild.
$expectedMachine = if ($Architecture -eq 'arm64') { 0xAA64 } else { 0x8664 }
foreach ($binary in (Get-ChildItem -LiteralPath $bundle -File | Where-Object { $_.Extension -in '.exe', '.dll' })) {
    $stream = [IO.File]::OpenRead($binary.FullName)
    $reader = [IO.BinaryReader]::new($stream)
    try {
        $stream.Position = 0x3C
        $peOffset = $reader.ReadInt32()
        $stream.Position = $peOffset
        if ($reader.ReadUInt32() -ne 0x4550) { throw "Invalid PE file: $($binary.Name)" }
        $machine = $reader.ReadUInt16()
        if ($machine -ne $expectedMachine) { throw "Architecture mismatch in $($binary.Name): expected $Architecture, PE machine 0x$($machine.ToString('X4'))." }
    } finally { $reader.Dispose() }
}
$artifacts = @()
if (-not $PortableOnly) {
    $bootstrapper = Join-Path $stage 'MicrosoftEdgeWebview2Setup.exe'
    Invoke-WebRequest -Uri 'https://go.microsoft.com/fwlink/p/?LinkId=2124703' -OutFile $bootstrapper -UseBasicParsing
    $signature = Get-AuthenticodeSignature -FilePath $bootstrapper
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
        throw 'WebView2 bootstrapper does not have a valid Microsoft signature.'
    }
    $installerScript = Join-Path $PSScriptRoot 'windows/installer.iss'
    & $IsccPath "/DAppVersion=$version" "/DBuildNumber=$buildNumber" "/DTargetArchitecture=$Architecture" "/DSourceDir=$bundle" "/DOutputDir=$OutputDirectory" "/DPackageName=$packageName" "/DWebViewBootstrapper=$bootstrapper" $installerScript
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compilation failed.' }
    $installer = Join-Path $OutputDirectory "$packageName-setup.exe"
    if (-not (Test-Path -LiteralPath $installer)) { throw 'Installer output is missing.' }
    $artifacts += $installer
}
$zip = Join-Path $OutputDirectory "$packageName-portable.zip"
Compress-Archive -Path $bundle -DestinationPath $zip -Force
$artifacts += $zip
$checksums = foreach ($artifact in $artifacts) {
    $hash = Get-FileHash -LiteralPath $artifact -Algorithm SHA256
    "$($hash.Hash.ToLowerInvariant())  $([IO.Path]::GetFileName($artifact))"
}
$checksums | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.sha256") -Encoding ascii
Write-Host "Windows $Architecture packages: $OutputDirectory"
