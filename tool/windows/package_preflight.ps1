# Shared packaging checks. No SDK replacement or machine-wide environment edits.
. (Join-Path $PSScriptRoot 'inno_setup.ps1')
. (Join-Path $PSScriptRoot 'build_performance.ps1')
. (Join-Path $PSScriptRoot 'package_version.ps1')

function Assert-PackageLocalDirectory([string]$Path) {
    $full = [IO.Path]::GetFullPath($Path)
    if ($full.StartsWith('\\') -or [IO.DriveInfo]::new([IO.Path]::GetPathRoot($full)).DriveType -eq 'Network') {
        throw "Use a local packaging/staging directory: $Path"
    }
    return $full
}

function Test-PackageWritableDirectory([string]$Path) {
    $null = [IO.Directory]::CreateDirectory($Path)
    $probe = Join-Path $Path ('si-write-' + [Guid]::NewGuid().ToString('N') + '.tmp')
    try { [IO.File]::WriteAllText($probe, 'probe') }
    finally { if ([IO.File]::Exists($probe)) { [IO.File]::Delete($probe) } }
}

function New-PackageStage([string]$StageRoot = '') {
    if (-not $StageRoot) {
        $StageRoot = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
    }
    $StageRoot = Assert-PackageLocalDirectory $StageRoot
    Test-PackageWritableDirectory $StageRoot
    # Keep the staging prefix short even when the GitHub workspace is deep.
    $stage = Join-Path $StageRoot ('si-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
    if (Test-Path -LiteralPath $stage) { throw 'Staging directory collision; retry preflight.' }
    $null = [IO.Directory]::CreateDirectory($stage)
    return (Resolve-Path -LiteralPath $stage).ProviderPath
}

function Assert-PackageSourcePaths([string]$Directory, [string[]]$RelativePaths) {
    foreach ($relative in $RelativePaths) {
        $full = [IO.Path]::GetFullPath((Join-Path $Directory $relative))
        $prefix = [IO.Path]::GetFullPath($Directory).TrimEnd('\') + '\'
        if ([IO.Path]::IsPathRooted($relative) -or $relative.Contains(':') -or (($relative.Replace('\','/') -split '/') -contains '..') -or
            -not $full.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or $full -match '["{}\r\n]') {
            throw "Unsupported installer resource path: $relative"
        }
        if ($full.Length -ge 240) {
            throw "Installer source path is $($full.Length) characters: $full. Use -StageRoot with a shorter local directory."
        }
    }
}

function Assert-PackageWebPaths([string]$WebDirectory, [string]$Bundle, [string]$BuildMode) {
    $manifest = Get-Content -LiteralPath (Join-Path $WebDirectory 'web-build.json') -Raw | ConvertFrom-Json
    $paths = if ($manifest.packageFormat -eq 'zip-v1') {
        @("data/flutter_assets/assets/web/$BuildMode/web.zip", "data/flutter_assets/assets/web/$BuildMode/web-build.json")
    } else { @($manifest.files | ForEach-Object { "data/flutter_assets/assets/web/$BuildMode/$($_.path)" }) }
    Assert-PackageSourcePaths -Directory $Bundle -RelativePaths $paths
}

function Get-PackagePeMachine([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    $reader = [IO.BinaryReader]::new($stream)
    try {
        if ($stream.Length -lt 64 -or $reader.ReadUInt16() -ne 0x5a4d) { throw "Invalid PE: $Path" }
        $stream.Position = 0x3c
        $offset = $reader.ReadUInt32()
        if ($offset -gt $stream.Length - 6) { throw "Invalid PE offset: $Path" }
        $stream.Position = $offset
        if ($reader.ReadUInt32() -ne 0x4550) { throw "Invalid PE signature: $Path" }
        return $reader.ReadUInt16()
    } finally { $reader.Dispose() }
}

function Get-PackageVisualStudio {
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) { throw 'Install Visual Studio C++ Desktop tools and the Windows SDK (vswhere missing).' }
    $installation = & $vswhere -latest -products '*' -property installationPath | Select-Object -First 1
    if (-not $installation -or -not (Test-Path -LiteralPath (Join-Path $installation 'VC/Auxiliary/Build/vcvarsall.bat'))) {
        throw 'Install the Visual Studio C++ Desktop workload and target architecture tools.'
    }
    return $installation
}

function Get-PackageRuntimeDirectory([string]$VisualStudio, [string]$Architecture) {
    $crt = Get-ChildItem -LiteralPath (Join-Path $VisualStudio 'VC/Redist/MSVC') -Directory |
        Where-Object Name -Match '^\d+\.\d+\.\d+$' | Sort-Object { [version]$_.Name } -Descending |
        ForEach-Object { Get-ChildItem -Path (Join-Path $_.FullName "$Architecture/Microsoft.VC*.CRT") -Directory -ErrorAction SilentlyContinue } |
        Select-Object -First 1
    if (-not $crt) { throw "Install the Visual Studio $Architecture redistributable components." }
    $required = @('msvcp140.dll', 'vcruntime140.dll')
    if ($Architecture -eq 'x64') { $required += 'vcruntime140_1.dll' }
    $machine = if ($Architecture -eq 'arm64') { 0xaa64 } else { 0x8664 }
    foreach ($file in $required) {
        $path = Join-Path $crt.FullName $file
        if (-not (Test-Path -LiteralPath $path) -or (Get-PackagePeMachine $path) -ne $machine) {
            throw "Missing or wrong-architecture VC runtime: $path"
        }
    }
    return $crt.FullName
}

function Get-PackageNugetMajorVersion([string]$Path) {
    $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($Path)
    if ($info.FileMajorPart -ge 6 -and $info.ProductName -match 'NuGet') { return $info.FileMajorPart }
    # Package managers can expose an opaque shim rather than nuget.exe itself.
    $output = & $Path help 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0 -and $output -match '(?im)^[^\r\n]*?NuGet[^\r\n\d]*(\d+)\.') { return [int]$Matches[1] }
    throw 'NuGet executable/launcher did not report a usable version.'
}

function Get-PackageNuget([switch]$Repair) {
    $command = Get-Command nuget.exe -ErrorAction SilentlyContinue
    $cached = Join-Path $env:LOCALAPPDATA 'SimultaneousInterpreter/build-cache/tools/nuget.exe'
    $candidates = @($(if ($command) { $command.Source })) + @(
        (Join-Path $env:USERPROFILE 'Documents/developments/nuget/nuget.exe'),
        $cached
    )
    foreach ($candidate in ($candidates | Where-Object { $_ } | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $candidate)) { continue }
        if ($candidate -eq $cached) {
            $signature = Get-AuthenticodeSignature -FilePath $candidate
            if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { continue }
        }
        try {
            if ((Get-PackageNugetMajorVersion $candidate) -ge 6) { return $candidate }
        } catch { Write-Host "Cannot use NuGet candidate: $candidate" }
    }
    if (-not $Repair) { throw 'NuGet CLI >= 6 is missing or invalid. Add nuget.exe to PATH or use -RepairDependencies.' }
    $directory = Join-Path $env:LOCALAPPDATA 'SimultaneousInterpreter/build-cache/tools'
    $null = [IO.Directory]::CreateDirectory($directory)
    $temporary = Join-Path $directory ([Guid]::NewGuid().ToString('N') + '.exe')
    $lock = Open-PackageToolCacheLock -Path (Join-Path $directory 'nuget.lock')
    try {
        # A concurrent preflight may have finished the same download while we waited.
        if (Test-Path -LiteralPath $cached) {
            $signature = Get-AuthenticodeSignature -FilePath $cached
            if ($signature.Status -eq 'Valid' -and $signature.SignerCertificate.Subject -match 'O=Microsoft Corporation' -and
                [Diagnostics.FileVersionInfo]::GetVersionInfo($cached).FileMajorPart -ge 6) { return $cached }
        }
        Invoke-WebRequest -Uri 'https://dist.nuget.org/win-x86-commandline/v6.12.1/nuget.exe' -OutFile $temporary -UseBasicParsing -TimeoutSec 60
        $signature = Get-AuthenticodeSignature -FilePath $temporary
        if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw 'NuGet download signature is invalid.' }
        $destination = Join-Path $directory 'nuget.exe'
        Move-Item -LiteralPath $temporary -Destination $destination -Force
        return $destination
    } finally { if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }; $lock.Dispose() }
}

function Invoke-PackageNativeProbe([string]$VisualStudio, [string]$Architecture, [string]$Stage) {
    $directory = Join-Path $Stage 'native-probe'
    $null = [IO.Directory]::CreateDirectory($directory)
    [IO.File]::WriteAllText((Join-Path $directory 'probe.cpp'), "#include <windows.h>`n#include <coroutine>`n#include <winrt/base.h>`n#include <windows.graphics.capture.h>`nint main() { return 0; }`n")
    $target = if ($Architecture -eq 'arm64') { 'arm64' } else { 'amd64' }
    $vcvars = Join-Path $VisualStudio 'VC/Auxiliary/Build/vcvarsall.bat'
    $commands = "@echo off`r`ncall `"$vcvars`" $target`r`nif errorlevel 1 exit /b 1`r`necho WindowsSDKVersion=%WindowsSDKVersion%`r`necho VCToolsVersion=%VCToolsVersion%`r`ncl /nologo /std:c++20 /EHsc /MD probe.cpp windowsapp.lib user32.lib crypt32.lib /Fe:probe.exe`r`nexit /b %errorlevel%`r`n"
    $script = Join-Path $directory 'compile.cmd'
    [IO.File]::WriteAllText($script, $commands, [Text.Encoding]::Default)
    Push-Location -LiteralPath $directory
    try {
        $output = & $script 2>&1 | Out-String
        $nativeExit = $LASTEXITCODE
        [IO.File]::WriteAllText((Join-Path $directory 'compile.log'), $output)
        if ($nativeExit -ne 0) { throw "C++20/Windows SDK/WinRT probe failed: $output" }
        $machine = if ($Architecture -eq 'arm64') { 0xaa64 } else { 0x8664 }
        if ((Get-PackagePeMachine (Join-Path $directory 'probe.exe')) -ne $machine) { throw 'Native compiler produced the wrong architecture.' }
    } finally { Pop-Location }
}

function Invoke-PackageInstaller([string]$Compiler, [string[]]$Arguments, [string]$LogPath) {
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $Compiler @Arguments 2>&1 | Tee-Object -FilePath $LogPath -ErrorAction Stop | ForEach-Object { Write-Host $_ }
        $compilerExit = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previousPreference }
    if ($compilerExit -ne 0) {
        $reason = Get-Content -LiteralPath $LogPath -Tail 16 | Out-String
        throw "Inno Setup failed. Compiler log: $LogPath`n$reason"
    }
}

function Invoke-PackageInstallerProbe([string]$Compiler, [string]$Stage) {
    $relative = 'payload/data/flutter_assets/assets/web/release/static/js/ColorPicker.vue_vue_type_script_setup_true_lang-中文.js'
    Assert-PackageSourcePaths $Stage @($relative)
    $source = Join-Path $Stage $relative
    $null = [IO.Directory]::CreateDirectory((Split-Path $source -Parent))
    [IO.File]::WriteAllText($source, 'preflight')
    $script = Join-Path $Stage 'installer-probe.iss'
    $messages = Join-Path $PSScriptRoot 'languages/ChineseSimplified.isl'
    $contents = "[Setup]`nAppName=Packaging preflight`nAppVersion=1`nDefaultDirName={tmp}\si-preflight`nUninstallable=no`nOutputDir=$Stage`nOutputBaseFilename=installer-probe`nCompression=none`nMergeDuplicateFiles=yes`n[Languages]`nName: `"chinesesimplified`"; MessagesFile: `"$messages`"`n[Files]`nSource: `"$source`"; DestDir: `"{app}`"`n"
    [IO.File]::WriteAllText($script, $contents, [Text.UTF8Encoding]::new($true))
    Invoke-PackageInstaller -Compiler $Compiler -Arguments @('/Qp', $script) -LogPath (Join-Path $Stage 'installer-probe.log')
}

function Invoke-WindowsPackagePreflight {
    param(
        [Parameter(Mandatory=$true)][string]$Workspace,
        [ValidateSet('web','build','universal')][string]$Operation = 'build',
        [ValidateSet('x64','arm64','universal')][string]$Architecture = 'x64',
        [ValidateSet('debug','release')][string]$BuildMode = 'release',
        [string]$OutputDirectory = '', [string]$StageRoot = '', [string]$IsccPath = '',
        [string]$PrebuiltWebDirectory = '', [string]$ReportPath = '', [string[]]$InputPackages = @(),
        [string]$ReleaseVersion = '', [int]$BuildNumber = 0,
        [switch]$SkipBuild, [switch]$SkipInstaller, [switch]$BuildOnly, [switch]$RepairDependencies
    )
    $ErrorActionPreference = 'Stop'
    $checks = [Collections.Generic.List[object]]::new()
    $state = @{StagePath=''; IsccPath=''; NugetPath=''; RuntimeDirectory=''; Bootstrapper=''}
    function Check([string]$Name, [scriptblock]$Action, [string]$Remedy, [string[]]$Requires = @()) {
        foreach ($required in $Requires) {
            if (@($checks | Where-Object { $_.name -eq $required -and $_.status -eq 'pass' }).Count -ne 1) {
                $checks.Add([pscustomobject]@{name=$Name;status='blocked';detail="Requires: $required";remedy="Resolve $required first."})
                Write-Host "[preflight] BLOCKED $Name (requires $required)"
                return
            }
        }
        try {
            $detail = & $Action
            $checks.Add([pscustomobject]@{name=$Name;status='pass';detail=($detail -join "`n");remedy=''})
            Write-Host "[preflight] PASS $Name"
        } catch {
            $checks.Add([pscustomobject]@{name=$Name;status='error';detail=$_.Exception.Message;remedy=$Remedy})
            Write-Host "[preflight] FAIL ${Name}: $($_.Exception.Message) $Remedy"
        }
    }
    Check 'PowerShell commands' {
        foreach ($name in @('Get-FileHash','Get-AuthenticodeSignature','ConvertTo-Json','Expand-Archive','Compress-Archive')) { Get-Command $name -ErrorAction Stop | Out-Null }
        "PowerShell $($PSVersionTable.PSVersion)"
    } 'Run packaging with pwsh -NoProfile.'
    Check 'Workspace' { if ($Operation -eq 'build') { $null = Assert-PackageLocalDirectory $Workspace }; if (-not (Test-Path -LiteralPath (Join-Path $Workspace 'apps/desktop/pubspec.yaml'))) { throw 'Desktop workspace missing.' }; $Workspace } 'Prepare a local checkout using tool/prepare_windows_debug.ps1.'
    if ($Operation -eq 'build') {
        Check 'Workspace packaging lock' {
            $directory = Join-Path $Workspace 'build/web-locks'
            $null = [IO.Directory]::CreateDirectory($directory)
            $handle = [IO.File]::Open((Join-Path $directory 'desktop.package.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
            $handle.Dispose()
            'No concurrent packaging task holds this workspace.'
        } 'Wait for the other task or use an isolated local checkout.' -Requires @('Workspace')
        Check 'Package identity input' {
            # Validate without consuming the persistent build counter.
            $probeNumber = if ($BuildNumber) { $BuildNumber } else { 65535 }
            $identity = Resolve-WindowsPackageVersion -Workspace $Workspace -ReleaseVersion $ReleaseVersion -BuildNumber $probeNumber
            $state.ProjectionName = "simultaneous-interpreter-$($identity.FullVersion)-windows-$Architecture-$BuildMode"
            $state.ProjectionName
        } 'Use a valid three-part version and build number in 1..65535.' -Requires @('Workspace')
    }
    if (-not $OutputDirectory) { $OutputDirectory = Join-Path $Workspace 'dist/windows' }
    if (-not $ReportPath) { $ReportPath = Join-Path $Workspace "build/package-preflight/$Operation-$Architecture-$BuildMode.json" }
    $ReportPath = [IO.Path]::GetFullPath($ReportPath)
    Check 'Output permissions and path' {
        Test-PackageWritableDirectory $OutputDirectory
        if ((Join-Path $OutputDirectory 'simultaneous-interpreter-65535.65535.65535+65535-windows-universal-release-setup.exe').Length -ge 240) { throw 'Output directory is too long for installer tools.' }
        $OutputDirectory
    } 'Choose a shorter writable OutputDirectory.'
    if ($Operation -ne 'web') {
        Check 'Short staging directory' { $state.StagePath = New-PackageStage $StageRoot; $state.StagePath } 'Use -StageRoot with a short local directory.'
        Check 'Free disk space' {
            $locations = @($state.StagePath,$OutputDirectory)
            if ($Operation -eq 'build' -and -not $SkipBuild) { $locations += $Workspace }
            foreach ($driveRoot in @($locations | Where-Object { -not $_.StartsWith('\\') } | ForEach-Object { [IO.Path]::GetPathRoot([IO.Path]::GetFullPath($_)) } | Sort-Object -Unique)) {
                $drive = [IO.DriveInfo]::new($driveRoot)
                $minimum = if ($SkipBuild -or $Operation -eq 'universal') { 2GB } else { 4GB }
                if ($drive.AvailableFreeSpace -lt $minimum) { throw "Less than $($minimum / 1GB) GiB free on $($drive.Name)" }
                "$($drive.Name): $([Math]::Round($drive.AvailableFreeSpace / 1GB, 1)) GiB free"
            }
        } 'Free disk space on the staging drive.' -Requires @('Short staging directory')
    }
    Check 'Node.js' {
        $expected = Get-Content -LiteralPath (Join-Path $Workspace 'config/web-build.json') -Raw | ConvertFrom-Json
        $version = & node --version 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0 -or $version -notmatch "^v$($expected.nodeMajor)\.") { throw "Expected Node $($expected.nodeMajor).x; found $version" }
        $version.Trim()
    } 'Install the Node.js version specified by config/web-build.json.'
    if ($InputPackages.Count) {
        Check 'Input package archives' {
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $identities = @()
            $unpackedBytes = 0L
            foreach ($package in $InputPackages) {
                $archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $package).ProviderPath)
                try {
                    $identityEntry = @($archive.Entries | Where-Object FullName -Match '^[^/\\]+[/\\]package-version\.json$')
                    if ($identityEntry.Count -ne 1 -or $identityEntry[0].Length -gt 65536) { throw 'Missing/invalid package identity.' }
                    $reader = [IO.StreamReader]::new($identityEntry[0].Open())
                    try { $identity = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
                    $roots = @($archive.Entries | ForEach-Object { $_.FullName.Replace('\','/').Split('/')[0] } | Sort-Object -Unique)
                    if ($roots.Count -ne 1 -or $roots[0] -notmatch '^simultaneous-interpreter-(\d+\.\d+\.\d+)\+(\d+)-windows-(x64|arm64)(?:-(debug|release))?$' -or
                        $Matches[1] -ne $identity.version -or $Matches[2] -ne [string]$identity.buildNumber -or $Matches[3] -ne $identity.architecture -or ($Matches[4] -and $Matches[4] -ne $BuildMode)) { throw 'ZIP root and package identity do not agree.' }
                    if ($identity.architecture -notin @('x64','arm64') -or ($identity.buildMode -and $identity.buildMode -ne $BuildMode) -or ($BuildMode -eq 'debug' -and -not $identity.buildMode)) { throw 'Package architecture or mode mismatch.' }
                    $destination = Join-Path $state.StagePath $identity.architecture
                    $entryNames = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                    foreach ($entry in $archive.Entries) {
                        $unpackedBytes += $entry.Length
                        $entryPath = [IO.Path]::GetFullPath((Join-Path $destination $entry.FullName))
                        if (-not $entryNames.Add($entryPath.TrimEnd('\'))) { throw 'Duplicate/aliased ZIP destination.' }
                        if ((($entry.ExternalAttributes -shr 16) -band 0xf000) -eq 0xa000 -or ($entry.ExternalAttributes -band 0x400) -ne 0) { throw 'ZIP links are not supported.' }
                    }
                    Assert-PackageSourcePaths $destination @($archive.Entries | Where-Object { -not $_.FullName.EndsWith('/') } | ForEach-Object FullName)
                    $identities += $identity
                } finally { $archive.Dispose() }
            }
            if ($identities.Count -ne 2 -or @($identities.architecture | Sort-Object -Unique).Count -ne 2 -or
                @($identities.version | Sort-Object -Unique).Count -ne 1 -or @($identities.buildNumber | Sort-Object -Unique).Count -ne 1) { throw 'Expected x64/ARM64 packages with one version and build number.' }
            $stagingDrive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($state.StagePath))
            if ($stagingDrive.AvailableFreeSpace -lt $unpackedBytes * 2 + 512MB) { throw 'Insufficient staging space for the expanded packages and installer output.' }
            'Input ZIP paths, modes and paired versions verified before extraction.'
        } 'Provide two matching portable packages or select a shorter StageRoot.' -Requires @('Short staging directory')
    }
    if ($Operation -eq 'web' -or ($Operation -eq 'build' -and -not $SkipBuild)) {
        Check 'Git' { $version = & git --version 2>&1 | Out-String; if ($LASTEXITCODE -ne 0) { throw 'Git failed.' }; $version.Trim() } 'Install Git and add it to PATH.'
        if (-not $PrebuiltWebDirectory) {
            Check 'npm' {
                $expected = Get-Content -LiteralPath (Join-Path $Workspace 'config/web-build.json') -Raw | ConvertFrom-Json
                $version = & npm --version 2>&1 | Out-String
                if ($LASTEXITCODE -ne 0 -or $version -notmatch "^$($expected.npmMajor)\.") { throw "Expected npm $($expected.npmMajor).x; found $version" }
                $version.Trim()
            } 'Install the npm version specified by config/web-build.json.'
        }
    }
    if ($PrebuiltWebDirectory) {
        Check 'Prebuilt Web input' { & node (Join-Path $Workspace 'tool/web_assets.cjs') verify --mode $BuildMode --artifact $PrebuiltWebDirectory | Out-Null; if ($LASTEXITCODE -ne 0) { throw 'Web artifact mode, files or digest is invalid.' }; $PrebuiltWebDirectory } 'Provide a complete matching Web artifact; do not mix Debug and Release.' -Requires @('Node.js')
        if ($Operation -eq 'build') {
            Check 'Projected installer resource paths' {
                Assert-PackageWebPaths -WebDirectory $PrebuiltWebDirectory -Bundle (Join-Path $state.StagePath $state.ProjectionName) -BuildMode $BuildMode
                'Web source paths fit the installer staging budget.'
            } 'Use a shorter StageRoot before building.' -Requires @('Prebuilt Web input','Package identity input','Short staging directory')
        }
    }
    if (($Operation -eq 'web' -or ($Operation -eq 'build' -and -not $SkipBuild)) -and -not $PrebuiltWebDirectory) {
        Check 'Web source checkout' {
            $source = Join-Path $Workspace 'web/conference-translation-control'
            $contextPath = Join-Path $Workspace 'build-source-context.json'
            if (Test-Path -LiteralPath $contextPath) {
                $context = Get-Content -LiteralPath $contextPath -Raw | ConvertFrom-Json
                if ($context.webRepository) { $source = $context.webRepository }
            }
            if (-not (Test-Path -LiteralPath (Join-Path $source '.git'))) { throw 'Web source is not initialized.' }
            if (-not (Test-Path -LiteralPath (Join-Path $source 'package.json')) -or -not (Test-Path -LiteralPath (Join-Path $source 'src'))) { throw 'Web source is incomplete.' }
            $dirty = & git -c 'safe.directory=*' -C $source status --porcelain --untracked-files=no 2>&1 | Out-String
            if ($LASTEXITCODE -ne 0 -or $dirty.Trim()) { throw 'Web source has tracked changes or cannot be read. Existing files are preserved.' }
            'Clean Web source available; build_web.ps1 will verify remote fetch and target commit.'
        } 'Initialize the private Web checkout with authorized credentials, or provide a verified PrebuiltWebDirectory.' -Requires @('Git')
    }
    if ($Operation -eq 'build') {
        if (-not $SkipBuild) {
            Check 'Dart target architecture' {
                $version = & dart --version 2>&1 | Out-String
                if ($LASTEXITCODE -ne 0 -or $version -notmatch "windows_$Architecture") { throw "Expected windows_$Architecture SDK; found $version" }
                $version.Trim()
            } 'Use the matching Flutter/Dart SDK; Windows Flutter does not cross-build between x64 and ARM64.'
            Check 'Flutter' {
                $output = & flutter --version --machine 2>&1 | Out-String
                if ($LASTEXITCODE -ne 0) { throw "Flutter failed: $output" }
                $info = $output.Substring($output.IndexOf('{')) | ConvertFrom-Json
                if ([version]$info.frameworkVersion -lt [version]'3.47.8') { throw 'Flutter >= 3.47.8 is required.' }
                $info.frameworkVersion
            } 'Repair the Flutter SDK before building.'
            Check 'NuGet' {
                $state.NugetPath = Get-PackageNuget -Repair:$RepairDependencies
                $null = & $state.NugetPath help 2>&1 | Out-String
                if ($LASTEXITCODE -ne 0) { throw 'NuGet CLI could not start.' }
                # CLI help is localized. Inspect executable metadata instead of
                # requiring the English "NuGet Version" banner.
                $major = Get-PackageNugetMajorVersion $state.NugetPath
                if ($major -lt 6) { throw 'NuGet >= 6 required.' }
                "$($state.NugetPath) (NuGet major $major)"
            } 'Use -RepairDependencies to acquire the signed NuGet CLI, or install it manually.'
            Check 'Visual Studio' { $state.VisualStudio = Get-PackageVisualStudio; $state.VisualStudio } 'Install C++ Desktop tools, target architecture tools, CMake and the Windows SDK.'
            Check 'CMake' {
                $cmake = if ($state.VisualStudio) { Join-Path $state.VisualStudio 'Common7/IDE/CommonExtensions/Microsoft/CMake/CMake/bin/cmake.exe' } else { '' }
                if (-not $cmake -or -not (Test-Path -LiteralPath $cmake)) { $cmake = (Get-Command cmake.exe -ErrorAction Stop).Source }
                $version = & $cmake --version 2>&1 | Out-String
                if ($LASTEXITCODE -ne 0 -or $version -notmatch 'cmake version (\d+\.\d+\.\d+)' -or [version]$Matches[1] -lt [version]'3.21.0') { throw 'CMake >= 3.21 is required for Visual Studio 2022 generators.' }
                $Matches[1]
            } 'Install the Visual Studio CMake component.' -Requires @('Visual Studio')
            Check 'C++20 and Windows SDK capability' { Invoke-PackageNativeProbe $state.VisualStudio $Architecture $state.StagePath; 'C++20, WinRT headers and Windows libraries linked successfully.' } 'Repair the target C++ toolchain/Windows SDK; inspect native-probe output.' -Requires @('Visual Studio','Short staging directory','Dart target architecture')
            Check 'Build output lock' {
                $configuration = if ($BuildMode -eq 'debug') { 'Debug' } else { 'Release' }
                $exe = Join-Path $Workspace "apps/desktop/build/windows/$Architecture/runner/$configuration/simultaneous_interpreter.exe"
                if ([IO.File]::Exists($exe)) { $handle = [IO.File]::Open($exe, 'Open', 'ReadWrite', 'None'); $handle.Dispose() }
                'Build output is writable.'
            } 'Close the app/debugger or build in an isolated local checkout.'
        }
        if (-not $BuildOnly) {
            Check 'Redistributable VC runtime' { if (-not $state.VisualStudio) { $state.VisualStudio = Get-PackageVisualStudio }; $state.RuntimeDirectory = Get-PackageRuntimeDirectory $state.VisualStudio $Architecture; $state.RuntimeDirectory } 'Install matching Visual Studio redistributable components.'
        }
    }
    if ($Operation -ne 'web' -and -not $SkipInstaller -and -not $BuildOnly) {
        Check 'Inno Setup' {
            if ($IsccPath) {
                $requestedCompiler = [IO.Path]::GetFullPath($IsccPath)
                $candidates = @(Get-InnoSetupCandidates | Where-Object { $_.Path -and [IO.Path]::GetFullPath($_.Path) -eq $requestedCompiler })
                if (-not $candidates.Count) { $candidates = @([pscustomobject]@{Path=$IsccPath;RegisteredVersion=''}) }
                $state.IsccPath = Find-CompatibleInnoSetup -Candidates $candidates
            } elseif ($RepairDependencies) { $state.IsccPath = Ensure-CompatibleInnoSetup }
            else { $state.IsccPath = Find-CompatibleInnoSetup }
            if (-not $state.IsccPath) { throw 'Inno Setup >= 6.3 is missing or incompatible.' }
            $state.IsccPath
        } 'Use -RepairDependencies or provide a compatible -IsccPath.'
        Check 'Installer capability' { Invoke-PackageInstallerProbe $state.IsccPath $state.StagePath; 'Unicode resources and installer compiler verified.' } 'Inspect installer-probe.log; use a shorter -StageRoot or repair Inno Setup.' -Requires @('Inno Setup','Short staging directory')
        Check 'WebView2 bootstrapper' { $state.Bootstrapper = Get-CachedWebViewBootstrapper; $state.Bootstrapper } 'Ensure Microsoft download access and a valid Microsoft-signed bootstrapper.' -Requires @('Installer capability')
    }
    $success = @($checks | Where-Object status -ne 'pass').Count -eq 0
    $report = [pscustomobject]@{schemaVersion=1;success=$success;operation=$Operation;architecture=$Architecture;buildMode=$BuildMode;repairDependencies=[bool]$RepairDependencies;
        checks=@($checks.ToArray());StagePath=$state.StagePath;IsccPath=$state.IsccPath;NugetPath=$state.NugetPath;
        RuntimeDirectory=$state.RuntimeDirectory;Bootstrapper=$state.Bootstrapper;reportPath=$ReportPath}
    $null = [IO.Directory]::CreateDirectory((Split-Path $ReportPath -Parent))
    if ($state.StagePath) {
        foreach ($log in @('native-probe/compile.log','installer-probe.log')) {
            $source = Join-Path $state.StagePath $log
            if (Test-Path -LiteralPath $source) {
                $destination = Join-Path (Split-Path $ReportPath -Parent) ("$Operation-$Architecture-$BuildMode-" + (Split-Path $log -Leaf))
                Copy-Item -LiteralPath $source -Destination $destination -Force
            }
        }
    }
    $report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $ReportPath -Encoding utf8
    if (-not $success) { throw "Packaging preflight failed; see $ReportPath" }
    return $report
}
