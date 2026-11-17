[CmdletBinding()]
param(
    [ValidateSet('debug', 'release')][string]$BuildMode = 'release',
    [ValidateSet('x64', 'arm64')]
    [string]$Architecture = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64') { 'arm64' } else { 'x64' }),
    [string]$Workspace = '',
    [string]$OutputDirectory = '',
    [string]$IsccPath = '',
    [string]$StartupUrl = '',
    [string]$ReleaseVersion = '',
    [string]$AppUpdateDefines = '',
    [int]$BuildNumber = 0,
    [string]$WebBranch = '',
    [string]$WebCommit = '',
    [string]$WebMode = '',
    [string]$AppBranch = '',
    [string]$PrebuiltWebDirectory = '',
    [switch]$SkipBuild,
    [switch]$PortableOnly,
    [switch]$BuildOnly,
    [ValidateSet('release','fast')][string]$Compression = 'release',
    [string]$WebCacheDirectory = '',
    [switch]$DisableWebCache, [switch]$OfflineWeb
)
$ErrorActionPreference = 'Stop'
if ($SkipBuild -and ($WebBranch -or $WebCommit -or $WebMode -or $AppBranch -or $PrebuiltWebDirectory -or $AppUpdateDefines)) {
    throw 'SkipBuild repackages existing binaries and cannot accept new Web build inputs.'
}
. (Join-Path $PSScriptRoot 'windows/build_performance.ps1')
. (Join-Path $PSScriptRoot 'windows/startup_config.ps1')
. (Join-Path $PSScriptRoot 'windows/package_version.ps1')
$StartupUrl = Get-WindowsStartupUrl $StartupUrl
if (-not $Workspace) { $Workspace = Join-Path $PSScriptRoot '..' }
$root = (Resolve-Path -LiteralPath $Workspace).ProviderPath
$updateBuildArguments = @()
if ($AppUpdateDefines) {
    $AppUpdateDefines = (Resolve-Path -LiteralPath $AppUpdateDefines).ProviderPath
    $updateConfig = Get-Content -LiteralPath $AppUpdateDefines -Raw | ConvertFrom-Json
    if (-not $updateConfig.APP_UPDATE_PUBLIC_KEYS -or -not $updateConfig.APP_UPDATE_SIGNERS) { throw 'Update configuration requires public keys and installer certificate pins.' }
    $updateKeys = $updateConfig.APP_UPDATE_PUBLIC_KEYS | ConvertFrom-Json
    foreach ($property in $updateKeys.PSObject.Properties) {
        if ([Convert]::FromBase64String($property.Value).Length -ne 32) { throw 'Ed25519 public keys must contain 32 bytes.' }
    }
    foreach ($pin in ($updateConfig.APP_UPDATE_SIGNERS -split ',')) {
        if ($pin -notmatch '^[a-fA-F0-9]{64}$') { throw 'Installer pins must be SHA-256 certificate fingerprints.' }
    }
    $updateBuildArguments += "--dart-define-from-file=$AppUpdateDefines"
}
$drive = [IO.Path]::GetPathRoot($root)
if ($root.StartsWith('\\') -or [IO.DriveInfo]::new($drive).DriveType -eq [IO.DriveType]::Network) {
    throw 'Package on a local drive. First run tool/prepare_windows_debug.ps1, then C:\si\tool\package_windows.ps1.'
}
if (-not $OutputDirectory) { $OutputDirectory = Join-Path $root 'dist/windows' }
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
if (-not $BuildOnly -and -not $PortableOnly -and -not $IsccPath) {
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
if (-not $BuildOnly -and -not $PortableOnly -and (-not $IsccPath -or -not (Test-Path -LiteralPath $IsccPath))) {
    throw 'Install Inno Setup 6.3 or newer (https://jrsoftware.org/isdl.php), or pass -IsccPath.'
}
$identity = Resolve-WindowsPackageVersion -Workspace $root -ReleaseVersion $ReleaseVersion -BuildNumber $BuildNumber
$version = $identity.Version
$buildNumber = $identity.BuildNumber
Write-Host "Packaging $BuildMode version: $($identity.FullVersion)"
$packageName = "simultaneous-interpreter-$version+$buildNumber-windows-$Architecture-$BuildMode"
$configuration = if ($BuildMode -eq 'debug') { 'Debug' } else { 'Release' }
$lockDirectory = Join-Path $root 'build/web-locks'
New-Item -ItemType Directory -Force -Path $lockDirectory | Out-Null
$packageLock = [IO.File]::Open((Join-Path $lockDirectory 'desktop.package.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
$previousPath = $env:PATH
try {
$packageTimings = [Collections.Generic.List[object]]::new()
$totalWatch = [Diagnostics.Stopwatch]::StartNew()
$phaseWatch = [Diagnostics.Stopwatch]::StartNew()
$completed = $false
$webTimings = Join-Path $OutputDirectory "$packageName.web-timings.json"
New-Item -ItemType Directory -Force $OutputDirectory | Out-Null
$release = Join-Path $root "apps/desktop/build/windows/$Architecture/runner/$configuration"
$nugetDirectory = Join-Path $env:USERPROFILE 'Documents/developments/nuget'
if ((Test-Path (Join-Path $nugetDirectory 'nuget.exe')) -and ($env:PATH -split ';') -notcontains $nugetDirectory) { $env:PATH = "$nugetDirectory;$env:PATH" }

if (-not $SkipBuild) {
    & (Join-Path $root 'tool/build_web.ps1') -Mode $BuildMode -WebBranch $WebBranch -WebCommit $WebCommit -WebMode $WebMode -AppBranch $AppBranch -PrebuiltWebDirectory $PrebuiltWebDirectory -CacheDirectory $WebCacheDirectory -DisableCache:$DisableWebCache -Offline:$OfflineWeb -TimingsPath $webTimings
    $expectedWebManifest = (Get-FileHash -LiteralPath (Join-Path $root "apps/desktop/assets/web/$BuildMode/web-build.json") -Algorithm SHA256).Hash
    Add-PackageTiming $packageTimings $phaseWatch 'web'
    # Flutter selects the target from the Dart SDK ABI; it has no Windows cross-build flag.
    $dartVersion = (& dart --version 2>&1 | Out-String)
    if ($LASTEXITCODE -ne 0 -or $dartVersion -notmatch "windows_$Architecture") {
        throw "Use the Windows $Architecture Flutter/Dart SDK and matching C++ toolchain (native or emulated). Dart reports: $dartVersion"
    }
    Push-Location $root
    try {
        & flutter --no-version-check pub get
        if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed.' }
        Add-PackageTiming $packageTimings $phaseWatch 'pub-get'
        & dart run tool/generate.dart
        if ($LASTEXITCODE -ne 0) { throw 'Code generation failed.' }
        Add-PackageTiming $packageTimings $phaseWatch 'code-generation'
        Push-Location (Join-Path $root 'apps/desktop')
        try {
            & flutter --no-version-check build windows "--$BuildMode" --no-pub '--dart-define=PACKAGED_APP=true' '--dart-define=SKIP_DEV_PAGE=true' "--build-name=$version" "--build-number=$buildNumber" @updateBuildArguments
            if ($LASTEXITCODE -ne 0) { throw 'Windows release build failed.' }
            Add-PackageTiming $packageTimings $phaseWatch 'flutter-windows'
        } finally { Pop-Location }
    } finally { Pop-Location }
}
foreach ($required in (@('simultaneous_interpreter.exe', 'flutter_windows.dll', 'flutter_inappwebview_windows_plugin.dll', 'WebView2Loader.dll', 'data/icudtl.dat', 'data/flutter_assets') + $(if ($BuildMode -eq 'release') { @('data/app.so') } else { @('data/flutter_assets/kernel_blob.bin') }))) {
    if (-not (Test-Path -LiteralPath (Join-Path $release $required))) { throw "Missing release file: $required. Build $Architecture first." }
}
$webResources = Join-Path $release "data/flutter_assets/assets/web/$BuildMode"
if (-not $SkipBuild -and (Get-FileHash -LiteralPath (Join-Path $webResources 'web-build.json') -Algorithm SHA256).Hash -ne $expectedWebManifest) {
    throw 'Packaged Web manifest differs from this build input. Another sync/build may have replaced the assets; rebuild in a dedicated local workspace.'
}
$webIdentity=Get-Content -LiteralPath (Join-Path $webResources 'web-build.json') -Raw | ConvertFrom-Json
& node (Join-Path $PSScriptRoot 'web_assets.cjs') verify --mode $BuildMode --artifact $webResources
if ($LASTEXITCODE -ne 0) { throw 'Packaged Web resources are invalid.' }
$webRoot = Join-Path $release 'data/flutter_assets/assets/web'
if (@(Get-ChildItem -LiteralPath $webRoot | Where-Object { $_.Name -ne $BuildMode }).Count -ne 0) { throw "$BuildMode contains unexpected Web/demo resources." }
if (-not (Test-Path -LiteralPath (Join-Path $release 'app-build.json'))) { throw 'Application mode metadata missing. Rebuild with this packaging script.' }
$appBuild = Get-Content -LiteralPath (Join-Path $release 'app-build.json') -Raw | ConvertFrom-Json
if ($appBuild.buildMode -ne $BuildMode) { throw 'Application build mode mismatch.' }
$binaryVersion = [Diagnostics.FileVersionInfo]::GetVersionInfo((Join-Path $release 'simultaneous_interpreter.exe')).ProductVersion
if ($binaryVersion -ne $identity.FullVersion) {
    throw "Built executable version '$binaryVersion' does not match '$($identity.FullVersion)'. Rebuild, or use -SkipBuild with the exact -ReleaseVersion and -BuildNumber of the existing binary."
}

Add-PackageTiming $packageTimings $phaseWatch 'validate-binary-and-web'
& node (Join-Path $PSScriptRoot 'windows/pe_dependencies.cjs') $release
if ($LASTEXITCODE -ne 0) { throw 'Native binaries depend on non-distributable Debug CRT libraries. Rebuild with PACKAGED_APP=true.' }
if ($BuildOnly) { $completed = $true; Write-Host "Built application: $release"; return }

# Stage in a new directory so old releases cannot leak into the installer.
$stage = Join-Path $root ("build/windows-package/" + [Guid]::NewGuid().ToString('N'))
$bundle = Join-Path $stage $packageName
New-Item -ItemType Directory -Force -Path $bundle, $OutputDirectory | Out-Null
Copy-Item -Path (Join-Path $release '*') -Destination $bundle -Recurse
Write-WindowsStartupConfig $bundle $StartupUrl
@{version = $version; buildNumber = $buildNumber; architecture = $Architecture; buildMode = $BuildMode; webMode = (Get-Content (Join-Path $webResources 'web-build.json') -Raw | ConvertFrom-Json).viteMode} |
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
& node (Join-Path $PSScriptRoot 'windows/pe_dependencies.cjs') $bundle (Join-Path $OutputDirectory "$packageName.native-dependencies.json")
if ($LASTEXITCODE -ne 0) { throw 'Packaged native runtime dependency audit failed.' }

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
Add-PackageTiming $packageTimings $phaseWatch 'stage-and-runtime'
$artifacts = @()
if (-not $PortableOnly) {
    $bootstrapper = Get-CachedWebViewBootstrapper
    Add-PackageTiming $packageTimings $phaseWatch 'webview-bootstrapper'
    $signature = Get-AuthenticodeSignature -FilePath $bootstrapper
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') {
        throw 'WebView2 bootstrapper does not have a valid Microsoft signature.'
    }
    $installerScript = Join-Path $PSScriptRoot 'windows/installer.iss'
    $compressionMethod = if ($Compression -eq 'fast') { 'lzma2/fast' } else { 'lzma2/ultra64' }
    & $IsccPath "/DCompressionMethod=$compressionMethod" "/DAppVersion=$version" "/DBuildNumber=$buildNumber" "/DBuildMode=$BuildMode" "/DTargetArchitecture=$Architecture" "/DSourceDir=$bundle" "/DOutputDir=$OutputDirectory" "/DPackageName=$packageName" "/DWebViewBootstrapper=$bootstrapper" $installerScript
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compilation failed.' }
    Add-PackageTiming $packageTimings $phaseWatch 'inno-setup'
    $installer = Join-Path $OutputDirectory "$packageName-setup.exe"
    if (-not (Test-Path -LiteralPath $installer)) { throw 'Installer output is missing.' }
    $artifacts += $installer
}
$zip = Join-Path $OutputDirectory "$packageName-portable.zip"
Compress-Archive -Path $bundle -DestinationPath $zip -Force
Add-PackageTiming $packageTimings $phaseWatch 'portable-zip'
$artifacts += $zip
$checksums = foreach ($artifact in $artifacts) {
    $hash = Get-FileHash -LiteralPath $artifact -Algorithm SHA256
    "$($hash.Hash.ToLowerInvariant())  $([IO.Path]::GetFileName($artifact))"
}
$checksums | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.sha256") -Encoding ascii
Write-Host "Windows $Architecture packages: $OutputDirectory"
$repositoryUrl=$webIdentity.webRepositoryUrl
if(-not $repositoryUrl){$repositoryUrl=(Get-Content -LiteralPath (Join-Path $root 'config/web-build.json') -Raw | ConvertFrom-Json).webRepositoryUrl}
$webCommitUrl="$repositoryUrl/commit/$($webIdentity.webCommit)"
@{version=$identity.FullVersion;buildMode=$BuildMode;architecture=$Architecture;webBranch=$webIdentity.webBranch;webCommit=$webIdentity.webCommit;webCommitUrl=$webCommitUrl;webMode=$webIdentity.viteMode;artifacts=$artifacts} |
    ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.result.json") -Encoding utf8
Write-Host "Web branch: $($webIdentity.webBranch)"
Write-Host "Web commit: $($webIdentity.webCommit)"
Write-Host "Web commit URL: $webCommitUrl"
$completed = $true
} finally {
    if ($totalWatch) {
        Add-PackageTiming $packageTimings $phaseWatch 'finalize'
        @{success=$completed; totalSeconds=[Math]::Round($totalWatch.Elapsed.TotalSeconds,3); compression=$Compression; buildOnly=[bool]$BuildOnly; phases=@($packageTimings.ToArray())} |
            ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $OutputDirectory "$packageName.timings.json") -Encoding utf8
    }
    $packageLock.Dispose()
    $env:PATH = $previousPath
}
