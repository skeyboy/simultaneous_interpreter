# Only run on a fresh, disposable GitHub-hosted x64 runner. Installs real packages.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Root)
$ErrorActionPreference = 'Stop'
if ($env:INSTALL_TEST_HOST -ne 'github-hosted' -or $env:RUNNER_ARCH -ne 'X64') {
    throw 'The package integration test needs an isolated x64 GitHub runner.'
}
$registry = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0}'
function Get-TestPackage([string]$Slot, [string]$Mode) {
    $files = @(Get-ChildItem -LiteralPath (Join-Path $Root $Slot) -Filter '*-setup.exe' -File)
    if ($files.Count -ne 1) { throw "Expected one $Slot installer" }
    $file = $files[0]
    $stem = $file.FullName -replace '-setup\.exe$', ''
    $record = Get-Content -LiteralPath "$stem.result.json" -Raw | ConvertFrom-Json
    $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($record.architecture -ne 'universal' -or $record.buildMode -ne 'release' -or $record.webMode -ne $Mode -or
        $record.sha256 -ne $hash -or (Get-Content -LiteralPath "$stem.sha256" -Raw).Trim() -ne "$hash  $($file.Name)") {
        throw "Invalid $Slot package identity or checksum"
    }
    $info = $file.VersionInfo
    $version = [version]$record.version.Replace('+', '.')
    $actual = [version]::new($info.FileMajorPart,$info.FileMinorPart,$info.FileBuildPart,$info.FilePrivatePart)
    if ($actual -ne $version -or $info.ProductName.TrimEnd() -cne "Simultaneous Interpreter [$Mode]") {
        throw "Wrong $Slot installer metadata ($actual, $($info.ProductName))"
    }
    Write-Host "Verified $Mode $version SHA-256 $hash"
    return @{ path=$file.FullName; version=$version; mode=$Mode }
}
function Invoke-Package($Package, [bool]$Blocked = $false) {
    $log = Join-Path $Root "$([guid]::NewGuid()).log"
    $process = Start-Process -FilePath $Package.path -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',"/LOG=`"$log`"") -PassThru
    if (!$process.WaitForExit(180000)) { throw "Install timed out: $($Package.path)" }
    if (($process.ExitCode -ne 0) -ne $Blocked -or ($Blocked -and !(Select-String -Path $log -SimpleMatch 'Update blocked:'))) {
        Get-Content $log -Tail 30
        throw "Unexpected installer exit $($process.ExitCode)"
    }
    Write-Host "Installer $($Package.version) blocked=$Blocked"
}
function Assert-Installed($Package) {
    $suffix = if ($Package.mode -eq 'production') { '' } else { "-$($Package.mode)" }
    $dir = (Get-ItemProperty -LiteralPath "$registry${suffix}_is1").InstallLocation.TrimEnd('\')
    if ($dir -ne "$env:LOCALAPPDATA\Programs\SimultaneousInterpreter$suffix") { throw "Unexpected path $dir" }
    $exe = Get-Item -LiteralPath "$dir\bin\x64\simultaneous_interpreter.exe"
    if ($exe.VersionInfo.ProductVersion.Replace('+','.') -ne $Package.version.ToString() -or
        (Get-Content -LiteralPath "$dir\bin\x64\update-environment.txt" -Raw) -cne $Package.mode) {
        throw "Wrong installed version or environment in $dir"
    }
    Write-Host "Verified $dir $($Package.version)"
}
$low = Get-TestPackage low production
$high = Get-TestPackage high production
$dev = Get-TestPackage dev development
if ($low.version -ge $high.version) { throw 'Expected increasing production versions' }
if ((Test-Path "${registry}_is1") -or (Test-Path "$registry-development_is1")) { throw 'Runner already has the application.' }
Invoke-Package $low
Assert-Installed $low
Invoke-Package $dev
Assert-Installed $dev
Invoke-Package $high
Assert-Installed $high
Invoke-Package $low $true
Assert-Installed $high
Assert-Installed $dev
$uninstall = Start-Process -FilePath "$env:LOCALAPPDATA\Programs\SimultaneousInterpreter\unins000.exe" -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -PassThru -Wait
if ($uninstall.ExitCode -ne 0 -or (Test-Path "${registry}_is1")) { throw 'Production uninstall failed' }
Invoke-Package $low
Assert-Installed $low
Invoke-Package $high
Assert-Installed $high
Assert-Installed $dev
