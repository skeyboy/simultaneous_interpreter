$ErrorActionPreference = 'Stop'
$helper = Join-Path $PSScriptRoot 'windows/package_version.ps1'
. $helper
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('si-version-' + [Guid]::NewGuid().ToString('N'))
$state = Join-Path $fixture 'state'
New-Item -ItemType Directory -Path (Join-Path $fixture 'apps/desktop') -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $fixture 'apps/desktop/pubspec.yaml'), "version: 0.1.0+1`n")
function Assert($condition, [string]$message) { if (-not $condition) { throw $message } }
try {
    $first = Resolve-WindowsPackageVersion -Workspace $fixture -StateDirectory $state
    $second = Resolve-WindowsPackageVersion -Workspace $fixture -StateDirectory $state
    Assert ($first.FullVersion -eq '0.1.0+2' -and $second.FullVersion -eq '0.1.0+3') 'Local builds must increment.'
    $release = Resolve-WindowsPackageVersion -Workspace $fixture -StateDirectory $state -ReleaseVersion 'v2.3.8'
    Assert ($release.FullVersion -eq '2.3.8+4') 'Release must set version without resetting build.'
    $ciX64 = Resolve-WindowsPackageVersion -Workspace $fixture -ReleaseVersion 'v2.3.8' -CiRunNumber 42
    $ciArm = Resolve-WindowsPackageVersion -Workspace $fixture -ReleaseVersion 'v2.3.8' -CiRunNumber 42
    Assert ($ciX64.FullVersion -eq '2.3.8+43' -and $ciX64.FullVersion -eq $ciArm.FullVersion) 'CI architectures/reruns must share identity.'
    $nextCi = Resolve-WindowsPackageVersion -Workspace $fixture -CiRunNumber 43
    Assert ($nextCi.BuildNumber -eq 44) 'New workflow runs must increment.'
    Assert ((Resolve-WindowsPackageVersion -Workspace $fixture -BuildNumber 77).FullVersion -eq '0.1.0+77') 'Explicit identity must be reproducible.'
    foreach ($bad in @('1.2', 'v1.2.3-rc.1', '65536.0.0', '1.2.3;bad')) {
        $rejected = $false
        try { Resolve-WindowsPackageVersion -Workspace $fixture -ReleaseVersion $bad -BuildNumber 1 | Out-Null } catch { $rejected = $true }
        Assert $rejected "Invalid release accepted: $bad"
    }
    $overflow = $false
    try { Resolve-WindowsPackageVersion -Workspace $fixture -CiRunNumber 65535 | Out-Null } catch { $overflow = $true }
    Assert $overflow 'Windows build overflow must fail.'
    $jobs = @(1..4 | ForEach-Object {
        Start-Job -ScriptBlock {
            param($helperFile, $workspace, $statePath)
            . $helperFile
            Resolve-WindowsPackageVersion -Workspace $workspace -StateDirectory $statePath
        } -ArgumentList $helper, $fixture, $state
    })
    try {
        $jobs | Wait-Job -Timeout 30 | Out-Null
        Assert (@($jobs | Where-Object State -ne 'Completed').Count -eq 0) 'Concurrent allocators failed.'
        $numbers = @($jobs | Receive-Job -ErrorAction Stop | ForEach-Object BuildNumber | Sort-Object)
        Assert (($numbers -join ',') -eq '5,6,7,8') 'Concurrent packages reused a build number.'
    } finally { $jobs | Remove-Job -Force }
    [IO.File]::WriteAllText((Join-Path $state 'build-number.json'), '{bad')
    $corrupt = $false
    try { Resolve-WindowsPackageVersion -Workspace $fixture -StateDirectory $state | Out-Null } catch { $corrupt = $true }
    Assert $corrupt 'Corrupt counter must not silently reset.'
    Write-Output 'Package versions: local increments, release version, CI identity, concurrency, invalid input and corrupted state passed.'
} finally {
    $resolved = (Resolve-Path -LiteralPath $fixture).ProviderPath
    if (-not $resolved.StartsWith([IO.Path]::GetTempPath(), [StringComparison]::OrdinalIgnoreCase) -or (Split-Path $resolved -Leaf) -notlike 'si-version-*') {
        throw 'Unsafe test cleanup path.'
    }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
