# Shared version resolution for local packaging and the CI matrix.
function Resolve-WindowsPackageVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Workspace,
        [string]$ReleaseVersion = '',
        [int]$BuildNumber = 0,
        [int]$CiRunNumber = 0,
        [string]$StateDirectory = ''
    )
    $pubspec = Get-Content -LiteralPath (Join-Path $Workspace 'apps/desktop/pubspec.yaml') -Raw
    if ($pubspec -notmatch '(?m)^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$') {
        throw 'Expected desktop pubspec version in major.minor.patch+build format.'
    }
    $defaultVersion = $Matches[1]
    $baseline = [int]$Matches[2]
    $version = if ($ReleaseVersion) { $ReleaseVersion -replace '^v', '' } else { $defaultVersion }
    if ($version -notmatch '^\d+\.\d+\.\d+$' -or @($version.Split('.') | Where-Object { [long]$_ -gt 65535 }).Count) {
        throw 'Release version must be major.minor.patch (optional leading v), each component <= 65535.'
    }
    $version = ($version.Split('.') | ForEach-Object { [int]$_ }) -join '.'
    if ($BuildNumber -lt 0 -or $CiRunNumber -lt 0 -or ($BuildNumber -and $CiRunNumber)) {
        throw 'Use either an explicit build number or a CI run number.'
    }
    if ($CiRunNumber) {
        # One workflow run is one package set; both architectures and reruns
        # intentionally share the same identity. New workflow runs increment it.
        $BuildNumber = $baseline + $CiRunNumber
    } elseif (-not $BuildNumber) {
        if (-not $StateDirectory) {
            $StateDirectory = Join-Path $env:LOCALAPPDATA 'SimultaneousInterpreter/packaging'
        }
        New-Item -ItemType Directory -Force -Path $StateDirectory | Out-Null
        $statePath = Join-Path $StateDirectory 'build-number.json'
        $lockPath = Join-Path $StateDirectory 'build-number.lock'
        $lock = $null
        $deadline = [DateTime]::UtcNow.AddSeconds(10)
        while (-not $lock) {
            try { $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None') }
            catch [IO.IOException] {
                if ([DateTime]::UtcNow -ge $deadline) { throw 'Packaging version allocator is busy.' }
                Start-Sleep -Milliseconds 50
            }
        }
        try {
            $last = $baseline
            if (Test-Path -LiteralPath $statePath) {
                $state = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
                if ($state.schemaVersion -ne 1 -or $state.lastBuild -isnot [long] -and $state.lastBuild -isnot [int] -or $state.lastBuild -lt 1) {
                    throw 'Invalid packaging build counter; restore the state instead of resetting it.'
                }
                $last = [Math]::Max($baseline, [long]$state.lastBuild)
            }
            $BuildNumber = $last + 1
            if ($BuildNumber -gt 65535) { throw 'Windows build number exhausted (maximum 65535).' }
            $temporary = Join-Path $StateDirectory ([Guid]::NewGuid().ToString('N') + '.tmp')
            [IO.File]::WriteAllText($temporary, (@{schemaVersion = 1; lastBuild = $BuildNumber} | ConvertTo-Json), [Text.UTF8Encoding]::new($false))
            if (Test-Path -LiteralPath $statePath) { [IO.File]::Replace($temporary, $statePath, ($statePath + '.bak')) }
            else { [IO.File]::Move($temporary, $statePath) }
        } finally { $lock.Dispose() }
    }
    if ($BuildNumber -lt 1 -or $BuildNumber -gt 65535) { throw 'Windows build number must be between 1 and 65535.' }
    [pscustomobject]@{ Version = $version; BuildNumber = $BuildNumber; FullVersion = "$version+$BuildNumber" }
}
