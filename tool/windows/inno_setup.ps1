function Find-CompatibleInnoSetup {
    param([version]$MinimumVersion = '6.3.0')
    $candidates = @()
    $command = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if ($command) { $candidates += $command.Source }
    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
        if ($base) {
            foreach ($folder in @('Inno Setup 7', 'Inno Setup 6')) {
                $candidates += Join-Path $base "$folder/ISCC.exe"
            }
        }
    }
    foreach ($candidate in ($candidates | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $candidate -PathType Leaf)) { continue }
        try {
            $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($candidate)
            $version = [version]::new($info.FileMajorPart, $info.FileMinorPart, $info.FileBuildPart, $info.FilePrivatePart)
            # Inno 7's launcher has zeroed version resources; ask its engine.
            if ($version.Major -eq 0) {
                $output = (& $candidate --version 2>&1 | Out-String).Trim()
                if ($LASTEXITCODE -ne 0 -or $output -notmatch '(?m)^([0-9]+\.[0-9]+\.[0-9]+)(?:\.[0-9]+)?\s*$') { continue }
                $version = [version]$Matches[1]
            }
            if ($version -ge $MinimumVersion) {
                Write-Host "Using Inno Setup $version at $candidate"
                return $candidate
            }
        } catch { Write-Host "Cannot validate Inno Setup at $candidate" }
    }
    return $null
}

function Ensure-CompatibleInnoSetup {
    param([version]$MinimumVersion = '6.3.0')
    $compiler = Find-CompatibleInnoSetup -MinimumVersion $MinimumVersion
    if ($compiler) { return $compiler }
    # Upgrade also installs a missing package. Never request a downgrade of a
    # compatible compiler already provided by GitHub's runner image.
    & choco upgrade innosetup --yes --no-progress | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup installation/upgrade failed.' }
    $compiler = Find-CompatibleInnoSetup -MinimumVersion $MinimumVersion
    if (-not $compiler) { throw "Inno Setup >= $MinimumVersion was not found after installation." }
    return $compiler
}
