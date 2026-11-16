# Build one canonical source entry per content hash. Inno merges entries that
# reference the same source path, while preserving each installed destination.
function Write-UniversalPayloadInclude {
    param(
        [Parameter(Mandatory=$true)][string]$X64Directory,
        [Parameter(Mandatory=$true)][string]$Arm64Directory,
        [Parameter(Mandatory=$true)][string]$IncludePath
    )
    $sources = @{}
    $lines = [Collections.Generic.List[string]]::new()
    $manifest = [Collections.Generic.List[object]]::new()
    $totalBytes = 0L; $uniqueBytes = 0L
    foreach ($architecture in @('x64','arm64')) {
        $directory = if ($architecture -eq 'x64') { $X64Directory } else { $Arm64Directory }
        $directory = (Resolve-Path -LiteralPath $directory).ProviderPath.TrimEnd('\')
        $condition = if ($architecture -eq 'x64') { 'not IsArm64' } else { 'IsArm64' }
        foreach ($file in (Get-ChildItem -LiteralPath $directory -Recurse -File | Sort-Object FullName)) {
            if (($file.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) { throw 'Payload links are not supported.' }
            $relative = $file.FullName.Substring($directory.Length + 1)
            $hash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()
            $key = "$($file.Length):$hash"
            if (-not $sources.ContainsKey($key)) { $sources[$key] = $file.FullName; $uniqueBytes += $file.Length }
            $source = $sources[$key]
            $parent = Split-Path $relative -Parent
            $destination = "{app}\bin\$architecture"
            if ($parent) { $destination += "\$parent" }
            # Fail closed instead of interpreting payload names as ISS syntax.
            if ($source -match '["{}\r\n]' -or $relative -match '["{}\r\n]') { throw 'Unsupported characters in installer payload path.' }
            $lines.Add("Source: `"$source`"; DestDir: `"$destination`"; DestName: `"$($file.Name)`"; Check: $condition; Flags: ignoreversion")
            $manifest.Add([pscustomobject]@{ architecture=$architecture; path=$relative; source=$source; sha256=$hash; bytes=$file.Length })
            $totalBytes += $file.Length
        }
    }
    [IO.File]::WriteAllLines($IncludePath, $lines, [Text.UTF8Encoding]::new($true))
    [pscustomobject]@{schemaVersion=1; fileCount=$manifest.Count; uniqueFileCount=$sources.Count;
        totalBytes=$totalBytes; uniqueBytes=$uniqueBytes; duplicateBytes=($totalBytes-$uniqueBytes); files=@($manifest.ToArray())}
}
