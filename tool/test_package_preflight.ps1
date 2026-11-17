$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/package_preflight.ps1')
Add-Type -AssemblyName System.IO.Compression.FileSystem
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('si-preflight-test-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $fixture 'workspace/apps/desktop'),(Join-Path $fixture 'workspace/config') -Force | Out-Null
$workspace = Join-Path $fixture 'workspace'
[IO.File]::WriteAllText((Join-Path $workspace 'apps/desktop/pubspec.yaml'), 'version: 1.2.3+4')
[IO.File]::WriteAllText((Join-Path $workspace 'config/web-build.json'), '{"nodeMajor":24,"npmMajor":11}')
$extraStages = @()
function Assert($condition, [string]$message) { if (-not $condition) { throw $message } }
function Expect-Failure([scriptblock]$Action, [string]$Message) {
    $failed = $false
    try { & $Action | Out-Null } catch { $failed = $true }
    Assert $failed $Message
}
function New-FixtureArchive([string]$Name, [string]$Architecture, [int]$Build = 4, [string]$Mode = 'release', [string]$ExtraPath = '') {
    $path = Join-Path $fixture ($Name + '.zip')
    $archive = [IO.Compression.ZipFile]::Open($path, [IO.Compression.ZipArchiveMode]::Create)
    try {
        $root = "simultaneous-interpreter-1.2.3+$Build-windows-$Architecture-$Mode"
        $entry = $archive.CreateEntry("$root/package-version.json")
        $writer = [IO.StreamWriter]::new($entry.Open())
        try { $writer.Write((@{version='1.2.3';buildNumber=$Build;architecture=$Architecture;buildMode=$Mode} | ConvertTo-Json)) } finally { $writer.Dispose() }
        if ($ExtraPath) { $null = $archive.CreateEntry($ExtraPath) }
    } finally { $archive.Dispose() }
    return $path
}
function Run-UniversalCheck([string]$Name, [string[]]$Packages = @()) {
    Invoke-WindowsPackagePreflight -Workspace $workspace -Operation universal -Architecture universal -SkipInstaller `
        -InputPackages $Packages -StageRoot $fixture -ReportPath (Join-Path $fixture "$Name.json")
}
try {
    $nugetShim = Join-Path $fixture 'nuget-shim.cmd'
    foreach ($banner in @('NuGet Version: 6.12.1','NuGet 版本: 6.12.1')) {
        [IO.File]::WriteAllText($nugetShim, "@echo off`r`necho $banner`r`nexit /b 0`r`n", [Text.Encoding]::Default)
        Assert ((Get-PackageNugetMajorVersion $nugetShim) -eq 6) 'Localized NuGet launcher version was not recognized.'
    }
    # The exact GitHub source path that failed in Inno 6 was 272 characters.
    $relative = 'data/flutter_assets/assets/web/release/static/js/ColorPicker.vue_vue_type_script_setup_true_lang-B9UHb5qt.js'
    $name = 'simultaneous-interpreter-0.1.0+12-windows-x64-release'
    $oldStage = 'D:/a/simultaneous_interpreter/simultaneous_interpreter/build/windows-package/1e823ca035474a2b845f2e4251b16184'
    Expect-Failure { Assert-PackageSourcePaths (Join-Path $oldStage $name) @($relative) } 'Deep CI staging must fail before compiler execution.'
    $shortRoot = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }
    $shortStage = New-PackageStage -StageRoot $shortRoot
    $extraStages += @{path=$shortStage;root=(Resolve-Path -LiteralPath $shortRoot).ProviderPath}
    Assert-PackageSourcePaths (Join-Path $shortStage $name) @($relative, 'data/中文 resource.txt')
    foreach ($invalid in @('../escape', 'payload/../escape', 'payload/file:stream', 'payload/{bad}.txt')) {
        Expect-Failure { Assert-PackageSourcePaths $shortStage @($invalid) } "Unsafe path accepted: $invalid"
    }
    Expect-Failure { New-PackageStage -StageRoot '\\server\share\stage' } 'Network staging was accepted.'
    Test-PackageWritableDirectory (Join-Path $fixture '中文 output [qa]')
    $compilerLog = Join-Path $fixture 'failed-compiler.log'
    $realNode = (Get-Command node.exe).Source
    Expect-Failure { Invoke-PackageInstaller -Compiler $realNode -Arguments @('-e','console.error("COMPILER_DEPENDENCY_ERROR");process.exit(7)') -LogPath $compilerLog } 'Compiler failure was swallowed.'
    Assert ((Get-Content -LiteralPath $compilerLog -Raw).Contains('COMPILER_DEPENDENCY_ERROR')) 'Original compiler stderr was not retained.'

    # Universal/repack operations must not require Flutter, NuGet or a compiler.
    $validX64 = New-FixtureArchive 'x64' 'x64'
    $validArm = New-FixtureArchive 'arm64' 'arm64'
    # Keep the test fixture short enough to accommodate ZIP roots too.
    $validReport = Invoke-WindowsPackagePreflight -Workspace $workspace -Operation universal -Architecture universal -SkipInstaller `
        -InputPackages @($validX64,$validArm) -StageRoot $shortRoot -ReportPath (Join-Path $fixture 'valid.json')
    $extraStages += @{path=$validReport.StagePath;root=(Resolve-Path -LiteralPath $shortRoot).ProviderPath}
    Assert $validReport.success 'Matching input archives rejected.'
    Assert (@($validReport.checks | Where-Object name -Match 'Flutter|NuGet|Visual Studio|C\+\+').Count -eq 0) 'Universal packaging required build-only dependencies.'
    $otherVersion = New-FixtureArchive 'arm64-other-version' 'arm64' 5
    Expect-Failure { Run-UniversalCheck 'wrong-version' @($validX64,$otherVersion) } 'Mixed versions accepted.'
    $debugArchive = New-FixtureArchive 'debug-arm64' 'arm64' 4 'debug'
    Expect-Failure { Run-UniversalCheck 'wrong-mode' @($validX64,$debugArchive) } 'Mixed modes accepted.'
    $traversal = New-FixtureArchive 'traversal' 'arm64' 4 'release' '../outside.txt'
    Expect-Failure { Run-UniversalCheck 'traversal' @($validX64,$traversal) } 'ZIP traversal accepted.'
    $corrupt = Join-Path $fixture 'corrupt.zip'
    [IO.File]::WriteAllText($corrupt, 'not a ZIP')

    # Independent failures are aggregated and written to the JSON report.
    $realNode = (Get-Command node.exe).Source
    function node { & $realNode -e 'console.log("v999.0.0")' }
    Expect-Failure { Run-UniversalCheck 'aggregate' @($validX64,$corrupt) } 'Broken dependencies were accepted.'
    Remove-Item Function:node
    $aggregate = Get-Content -LiteralPath (Join-Path $fixture 'aggregate.json') -Raw | ConvertFrom-Json
    Assert (-not $aggregate.success) 'Failed preflight reported success.'
    Assert (@($aggregate.checks | Where-Object { $_.status -eq 'error' -and $_.name -in @('Node.js','Input package archives') }).Count -eq 2) 'Dependency errors were not aggregated.'
    Assert (@($aggregate.checks | Where-Object { $_.status -eq 'error' -and -not $_.remedy }).Count -eq 0) 'Missing remediation guidance.'
    Expect-Failure {
        Invoke-WindowsPackagePreflight -Workspace $workspace -Operation universal -Architecture universal -StageRoot $fixture `
            -IsccPath (Join-Path $fixture 'missing-iscc.exe') -ReportPath (Join-Path $fixture 'missing-compiler.json')
    } 'Missing installer compiler accepted.'
    $missingCompiler = Get-Content -LiteralPath (Join-Path $fixture 'missing-compiler.json') -Raw | ConvertFrom-Json
    Assert (@($missingCompiler.checks | Where-Object { $_.name -eq 'Inno Setup' -and $_.status -eq 'error' }).Count -eq 1) 'Missing compiler was not diagnosed.'
    Assert (@($missingCompiler.checks | Where-Object { $_.name -eq 'Installer capability' -and $_.status -eq 'blocked' }).Count -eq 1) 'Dependent compiler probe was not blocked.'

    # Existing binaries can be repackaged without loading the build SDK.
    function Get-PackageVisualStudio { return $fixture }
    function Get-PackageRuntimeDirectory { return $fixture }
    $repack = Invoke-WindowsPackagePreflight -Workspace $workspace -Operation build -Architecture x64 -SkipBuild -SkipInstaller `
        -StageRoot $fixture -ReportPath (Join-Path $fixture 'repack.json')
    Assert $repack.success 'Repack preflight failed.'
    Assert (@($repack.checks | Where-Object name -Match '^Dart|^Flutter|^NuGet|^CMake|^C\+\+').Count -eq 0) 'Repack checked unnecessary SDK dependencies.'
    $lock = [IO.File]::Open((Join-Path $workspace 'build/web-locks/desktop.package.lock'), 'Open', 'ReadWrite', 'None')
    try {
        Expect-Failure { Invoke-WindowsPackagePreflight -Workspace $workspace -SkipBuild -SkipInstaller -StageRoot $fixture -ReportPath (Join-Path $fixture 'locked.json') } 'Concurrent packaging lock was ignored.'
        $locked = Get-Content -LiteralPath (Join-Path $fixture 'locked.json') -Raw | ConvertFrom-Json
        Assert (@($locked.checks | Where-Object { $_.name -eq 'Workspace packaging lock' -and $_.status -eq 'error' }).Count -eq 1) 'Workspace lock was not diagnosed.'
    } finally { $lock.Dispose() }
    Write-Host 'Package preflight: short staging, Unicode, unsafe paths, paired/mismatched/corrupt archives, aggregated diagnostics and SDK-free repack passed.'
} finally {
    foreach ($stage in $extraStages) {
        $resolved = [IO.Path]::GetFullPath($stage.path)
        if (-not $resolved.StartsWith($stage.root.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase) -or (Split-Path $resolved -Leaf) -notmatch '^si-[a-f0-9]{12}$') { throw 'Unsafe stage cleanup.' }
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
    $checked = [IO.Path]::GetFullPath($fixture)
    if (-not $checked.StartsWith([IO.Path]::GetTempPath(), [StringComparison]::OrdinalIgnoreCase) -or (Split-Path $checked -Leaf) -notlike 'si-preflight-test-*') { throw 'Unsafe fixture cleanup.' }
    Remove-Item -LiteralPath $checked -Recurse -Force
}
