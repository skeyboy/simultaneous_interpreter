[CmdletBinding()]
param(
    [ValidateSet('debug','release')][string]$BuildMode = 'release',
    [Parameter(Mandatory = $true)][string]$X64Package,
    [Parameter(Mandatory = $true)][string]$Arm64Package,
    [string]$OutputDirectory = '',
    [string]$IsccPath = '',
    [string]$StartupUrl = '',
    [string]$StageRoot = '',
    [switch]$RepairDependencies,
    [switch]$PreflightOnly,
    [switch]$ValidateOnly,
    [ValidateSet('release','fast')][string]$Compression = 'release'
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/build_performance.ps1')
. (Join-Path $PSScriptRoot 'windows/startup_config.ps1')
. (Join-Path $PSScriptRoot 'windows/universal_payload.ps1')
. (Join-Path $PSScriptRoot 'windows/package_preflight.ps1')
$StartupUrl = Get-WindowsStartupUrl $StartupUrl
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root 'dist/windows' }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
$preflight = Invoke-WindowsPackagePreflight -Workspace $root -Operation universal -Architecture universal -BuildMode $BuildMode `
    -OutputDirectory $OutputDirectory -StageRoot $StageRoot -IsccPath $IsccPath -SkipInstaller:$ValidateOnly `
    -InputPackages @($X64Package, $Arm64Package) -RepairDependencies:$RepairDependencies
if ($PreflightOnly) { Write-Host "Preflight report: $($preflight.reportPath)"; return }
$IsccPath = $preflight.IsccPath
$stage = $preflight.StagePath
Add-Type -AssemblyName System.IO.Compression.FileSystem
$packageTimings = [Collections.Generic.List[object]]::new()
$totalWatch = [Diagnostics.Stopwatch]::StartNew()
$phaseWatch = [Diagnostics.Stopwatch]::StartNew()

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
        Assert-PackageSourcePaths -Directory $destination -RelativePaths @($archive.Entries | Where-Object { -not $_.FullName.EndsWith('/') } | ForEach-Object FullName)
    } finally { $archive.Dispose() }
    Expand-Archive -LiteralPath $packagePath -DestinationPath $destination
    $folders = @(Get-ChildItem -LiteralPath $destination)
    if ($folders.Count -ne 1 -or -not $folders[0].PSIsContainer -or
        $folders[0].Name -notmatch "^simultaneous-interpreter-(\d+\.\d+\.\d+)\+(\d+)-windows-$Architecture(?:-$BuildMode)?`$") {
        throw "Expected one $Architecture portable-package directory in $packagePath."
    }
    $version = $Matches[1]
    $buildNumber = $Matches[2]
    $bundle = $folders[0].FullName
    foreach ($required in (@('simultaneous_interpreter.exe', 'flutter_windows.dll', 'flutter_inappwebview_windows_plugin.dll', 'WebView2Loader.dll', 'msvcp140.dll', 'vcruntime140.dll', 'data/icudtl.dat', 'data/flutter_assets') + $(if($BuildMode -eq 'release'){@('data/app.so')}else{@('data/flutter_assets/kernel_blob.bin')}))) {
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
    $packageIdentity = Get-Content -LiteralPath (Join-Path $bundle 'package-version.json') -Raw | ConvertFrom-Json
    if ($packageIdentity.PSObject.Properties['buildMode'] -and $packageIdentity.buildMode -ne $BuildMode) { throw 'Package application build mode mismatch.' }
    if ($BuildMode -eq 'debug' -and -not $packageIdentity.PSObject.Properties['buildMode']) { throw 'Debug package requires explicit mode metadata.' }
    if ($BuildMode -eq 'release') {
    $aot = [IO.File]::ReadAllBytes((Join-Path $bundle 'data/app.so'))
    $expectedElfMachine = if ($Architecture -eq 'arm64') { 183 } else { 62 }
    if ($aot.Length -lt 20 -or [BitConverter]::ToUInt32($aot, 0) -ne 0x464C457F -or
        $aot[4] -ne 2 -or $aot[5] -ne 1 -or [BitConverter]::ToUInt16($aot, 18) -ne $expectedElfMachine) {
        throw "AOT snapshot architecture mismatch: expected $Architecture."
    }
    } elseif (Test-Path -LiteralPath (Join-Path $bundle 'data/app.so')) { throw 'Debug payload contains a stale Release AOT snapshot.' }
    return [pscustomobject]@{
        Version = $version; BuildNumber = $buildNumber; Architecture = $Architecture; BuildMode = $BuildMode
        Bundle = $bundle; BinaryCount = $binaries.Count; Package = $packagePath
        SHA256 = (Get-FileHash -LiteralPath $packagePath -Algorithm SHA256).Hash.ToLowerInvariant()
    }
}

$x64 = Expand-VerifiedPackage $X64Package 'x64'
$arm64 = Expand-VerifiedPackage $Arm64Package 'arm64'
foreach ($payload in @($x64,$arm64)) {
    & node (Join-Path $PSScriptRoot 'windows/pe_dependencies.cjs') $payload.Bundle (Join-Path $stage "$($payload.Architecture)-native-dependencies.json")
    if ($LASTEXITCODE -ne 0) { throw "Cannot publish $($payload.Architecture): native Debug CRT dependencies detected." }
}
Add-PackageTiming $packageTimings $phaseWatch 'expand-and-validate-payloads'
if ($x64.Version -ne $arm64.Version -or $x64.BuildNumber -ne $arm64.BuildNumber) {
    throw 'Both architectures must have the same application version and build number.'
}
$webIdentities = @()
foreach ($payload in @($x64, $arm64)) {
    $webRoot = Join-Path $payload.Bundle 'data/flutter_assets/assets/web'
    if (@(Get-ChildItem -LiteralPath $webRoot | Where-Object Name -ne $BuildMode).Count) { throw 'Mixed Web resource modes in payload.' }
    $webPath = Join-Path $webRoot $BuildMode
    $identityJson = & node (Join-Path $PSScriptRoot 'web_assets.cjs') verify --mode $BuildMode --artifact $webPath
    if ($LASTEXITCODE -ne 0) { throw "Invalid Web resources in $($payload.Architecture) payload." }
    $webIdentities += ($identityJson | ConvertFrom-Json)
}
if (@($webIdentities | Where-Object packageFormat -ne 'zip-v1').Count) { throw 'Universal payloads must contain ZIP Web resources. Rebuild legacy packages.' }
if ($webIdentities[0].archiveSha256 -ne $webIdentities[1].archiveSha256) { throw 'Both architectures must contain the identical Web ZIP.' }
$updateEnvironment = $webIdentities[0].viteMode
if ($updateEnvironment -cnotmatch '^[a-z0-9_-]{1,60}$' -or $webIdentities[1].viteMode -cne $updateEnvironment) { throw 'Invalid or mixed update environments.' }
foreach ($payload in @($x64, $arm64)) {
    $marker = Get-Content -LiteralPath (Join-Path $payload.Bundle 'update-environment.txt') -Raw
    if ($marker -cne $updateEnvironment) { throw 'Update environment differs from packaged Web mode.' }
}
if ($webIdentities[0].webCommit -ne $webIdentities[1].webCommit -or $webIdentities[0].resourceSha256 -ne $webIdentities[1].resourceSha256 -or $webIdentities[0].runtimeProfile -ne $webIdentities[1].runtimeProfile) {
    throw 'Both architectures must contain the same Web commit, environment and resource digest.'
}
Write-WindowsStartupConfig $x64.Bundle $StartupUrl
Write-WindowsStartupConfig $arm64.Bundle $StartupUrl
Add-PackageTiming $packageTimings $phaseWatch 'validate-web'
$payloadInclude = Join-Path $stage 'payload-files.iss'
$payloadManifest = Write-UniversalPayloadInclude -X64Directory $x64.Bundle -Arm64Directory $arm64.Bundle -IncludePath $payloadInclude
$payloadManifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $stage 'payload-files.json') -Encoding utf8
Write-Host ("Payload deduplication: {0} entries, {1} unique sources, {2:N2} MiB identical content stored once." -f $payloadManifest.fileCount, $payloadManifest.uniqueFileCount, ($payloadManifest.duplicateBytes / 1MB))
$packageName = "simultaneous-interpreter-$($x64.Version)+$($x64.BuildNumber)-windows-universal-$BuildMode"
$compressionMethod = if ($Compression -eq 'fast') { 'lzma2/fast' } else { 'lzma2/ultra64' }
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
@{ Packages = @($x64, $arm64); BuildMode=$BuildMode; StartupUrl = $StartupUrl; Selection = @{ x64 = 'bin/x64'; arm64 = 'bin/arm64' };
    Compression = @{ method=$compressionMethod; fileCount=$payloadManifest.fileCount; uniqueFileCount=$payloadManifest.uniqueFileCount;
        totalBytes=$payloadManifest.totalBytes; uniqueBytes=$payloadManifest.uniqueBytes; duplicateBytes=$payloadManifest.duplicateBytes;
        include=$payloadInclude; manifest=(Join-Path $stage 'payload-files.json') } } |
    ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.inputs.json") -Encoding utf8
Add-PackageTiming $packageTimings $phaseWatch 'deduplicate-and-manifest'
if ($ValidateOnly) {
    Write-Host "Both payloads verified. Staging: $stage (installer compilation skipped)."
    return
}

$bootstrapper = Join-Path $stage 'MicrosoftEdgeWebview2Setup.exe'
Copy-Item -LiteralPath $preflight.Bootstrapper -Destination $bootstrapper
$signature = Get-AuthenticodeSignature -FilePath $bootstrapper
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
    throw 'WebView2 bootstrapper does not have a valid Microsoft signature.'
}
Add-PackageTiming $packageTimings $phaseWatch 'webview-bootstrapper'
$arguments = @(
    "/DCompressionMethod=$compressionMethod",
    "/DAppVersion=$($x64.Version)", "/DBuildNumber=$($x64.BuildNumber)", '/DTargetArchitecture=universal',
    "/DBuildMode=$BuildMode", "/DUpdateEnvironment=$updateEnvironment",
    "/DX64SourceDir=$($x64.Bundle)", "/DArm64SourceDir=$($arm64.Bundle)",
    "/DUniversalFilesInclude=$payloadInclude",
    "/DOutputDir=$OutputDirectory", "/DPackageName=$packageName", "/DWebViewBootstrapper=$bootstrapper",
    (Join-Path $PSScriptRoot 'windows/installer.iss')
)
Invoke-PackageInstaller -Compiler $IsccPath -Arguments $arguments -LogPath (Join-Path $OutputDirectory "$packageName.inno.log")
Add-PackageTiming $packageTimings $phaseWatch 'inno-setup'
$installer = Join-Path $OutputDirectory "$packageName-setup.exe"
if (-not (Test-Path -LiteralPath $installer)) { throw 'Universal installer output is missing.' }
$hash = (Get-FileHash -LiteralPath $installer -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  $([IO.Path]::GetFileName($installer))" |
    Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.sha256") -Encoding ascii
Write-Host "Universal Windows installer: $installer"
$repositoryUrl=$webIdentities[0].webRepositoryUrl
if(-not $repositoryUrl){$repositoryUrl=(Get-Content -LiteralPath (Join-Path $root 'config/web-build.json') -Raw | ConvertFrom-Json).webRepositoryUrl}
$webCommitUrl="$repositoryUrl/commit/$($webIdentities[0].webCommit)"
@{version="$($x64.Version)+$($x64.BuildNumber)";buildMode=$BuildMode;architecture='universal';webBranch=$webIdentities[0].webBranch;webCommit=$webIdentities[0].webCommit;webResourceSha256=$webIdentities[0].resourceSha256;webArchiveSha256=$webIdentities[0].archiveSha256;webCommitUrl=$webCommitUrl;webMode=$webIdentities[0].viteMode;installer=$installer;sha256=$hash} |
    ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.result.json") -Encoding utf8
Write-Host "Web branch: $($webIdentities[0].webBranch)"
Write-Host "Web commit: $($webIdentities[0].webCommit)"
Write-Host "Web commit URL: $webCommitUrl"

Add-PackageTiming $packageTimings $phaseWatch 'finalize'
@{success=$true;totalSeconds=[Math]::Round($totalWatch.Elapsed.TotalSeconds,3);compression=$Compression;phases=@($packageTimings.ToArray())} |
    ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.timings.json") -Encoding utf8
