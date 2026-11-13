function Get-InnoSetupCandidates {
    # Runner images may install under a path that is absent from the job PATH.
    foreach ($registry in @(
        'HKLM:/SOFTWARE/Microsoft/Windows/CurrentVersion/Uninstall/*',
        'HKLM:/SOFTWARE/WOW6432Node/Microsoft/Windows/CurrentVersion/Uninstall/*',
        'HKCU:/SOFTWARE/Microsoft/Windows/CurrentVersion/Uninstall/*',
        'HKCU:/SOFTWARE/WOW6432Node/Microsoft/Windows/CurrentVersion/Uninstall/*'
    )) {
        foreach ($entry in (Get-ItemProperty $registry -ErrorAction SilentlyContinue | Where-Object DisplayName -Like 'Inno Setup*')) {
            $directory = $entry.InstallLocation
            if (-not $directory -and $entry.DisplayIcon) {
                $icon = ($entry.DisplayIcon -replace ',\d+$', '').Trim('"')
                $directory = Split-Path $icon -Parent
            }
            if ($directory) {
                [pscustomobject]@{ Path = Join-Path $directory 'ISCC.exe'; RegisteredVersion = $entry.DisplayVersion }
            }
        }
    }
    $command = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($command) { [pscustomobject]@{ Path = $command.Source; RegisteredVersion = '' } }
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if ($base) {
            foreach ($folder in @('Inno Setup 7', 'Inno Setup 6')) {
                [pscustomobject]@{ Path = Join-Path $base "$folder/ISCC.exe"; RegisteredVersion = '' }
            }
        }
    }
}

function Get-InnoSetupCompilerVersion {
    param([string]$Path, [string]$RegisteredVersion = '')
    $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($Path)
    if ($info.FileMajorPart -gt 0) {
        return [version]::new($info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart, $info.FilePrivatePart)
    }
    # ISCC launchers can have zeroed resources. Use the matching installation's
    # registered DisplayVersion instead of a switch unsupported by Inno 6.
    if ($RegisteredVersion -match '^([0-9]+\.[0-9]+\.[0-9]+(?:\.[0-9]+)?)$') {
        return [version]$Matches[1]
    }
    # Portable Inno 7 may have no registry entry.
    $output = (& $Path --version 2>&1 | Out-String).Trim()
    if ($LASTEXITCODE -eq 0 -and $output -match '(?m)^([0-9]+\.[0-9]+\.[0-9]+)(?:\.[0-9]+)?\s*$') {
        return [version]$Matches[1]
    }
    return $null
}

function Find-CompatibleInnoSetup {
    param([version]$MinimumVersion = '6.3.0', [object[]]$Candidates = $null)
    if ($null -eq $Candidates) { $Candidates = @(Get-InnoSetupCandidates) }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($candidate in $Candidates) {
        $path = $candidate.Path
        if (-not $path -or -not $seen.Add($path) -or -not (Test-Path -LiteralPath $path -PathType Leaf)) { continue }
        try {
            $version = Get-InnoSetupCompilerVersion -Path $path -RegisteredVersion $candidate.RegisteredVersion
            if ($version -and $version -ge $MinimumVersion) {
                Write-Host "Using Inno Setup $version at $path"
                return $path
            }
            Write-Host "Inno Setup at $path does not report a supported version (reported: $version)."
        } catch { Write-Host "Cannot validate Inno Setup at ${path}: $($_.Exception.Message)" }
    }
    return $null
}

function Ensure-CompatibleInnoSetup {
    param([version]$MinimumVersion = '6.3.0')
    $compiler = Find-CompatibleInnoSetup -MinimumVersion $MinimumVersion
    if ($compiler) { return $compiler }
    & choco upgrade innosetup --yes --no-progress | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup installation/upgrade failed.' }
    $compiler = Find-CompatibleInnoSetup -MinimumVersion $MinimumVersion
    if (-not $compiler) { throw "Inno Setup >= $MinimumVersion was not found after installation." }
    return $compiler
}
