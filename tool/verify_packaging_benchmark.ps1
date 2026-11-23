[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Directory)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Read-Payload([string]$Name) {
    $zip = @(Get-ChildItem -LiteralPath (Join-Path $Directory $Name) -Filter '*-portable.zip')
    if ($zip.Count -ne 1) { throw "Expected one portable archive: $Name" }
    $archive = [IO.Compression.ZipFile]::OpenRead($zip[0].FullName)
    $hashes = @{}; $web = $null; $version = $null
    try {
        foreach ($entry in $archive.Entries) {
            if ($entry.FullName.EndsWith('/')) { continue }
            $stream = $entry.Open(); $sha = [Security.Cryptography.SHA256]::Create()
            try { $hashes[$entry.FullName] = ([BitConverter]::ToString($sha.ComputeHash($stream))).Replace('-','').ToLowerInvariant() }
            finally { $sha.Dispose(); $stream.Dispose() }
            if ($entry.FullName.EndsWith('/assets/web/release/web-build.json') -or $entry.FullName.EndsWith('/package-version.json')) {
                $reader = [IO.StreamReader]::new($entry.Open())
                try { $json = $reader.ReadToEnd() | ConvertFrom-Json } finally { $reader.Dispose() }
                if ($entry.FullName.EndsWith('/web-build.json')) { $web=$json; $webPrefix=$entry.FullName.Substring(0,$entry.FullName.Length-'web-build.json'.Length) }
                else { $version=$json }
            }
        }
        if (-not $web -or -not $version -or $web.appMode -ne 'release' -or $version.buildMode -ne 'release') { throw 'Missing/mixed payload metadata' }
        if ($web.packageFormat -eq 'zip-v1') {
            if ($hashes[$webPrefix+'web.zip'] -ne $web.archiveSha256) { throw 'Invalid Web ZIP digest' }
            if (@($hashes.Keys | Where-Object { $_.StartsWith($webPrefix) }).Count -ne 2) { throw 'Stale packaged Web files' }
            $stream=$archive.GetEntry($webPrefix+'web.zip').Open()
            $inner=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Read)
            try {
                if ($inner.Entries.Count -ne $web.files.Count+1) { throw 'Stale ZIP entries' }
                foreach($file in $web.files){
                    $entry=$inner.GetEntry($file.path)
                    if(-not $entry){throw "Missing ZIP entry: $($file.path)"}
                    $input=$entry.Open();$sha=[Security.Cryptography.SHA256]::Create()
                    try{$hash=([BitConverter]::ToString($sha.ComputeHash($input))).Replace('-','').ToLowerInvariant()}
                    finally{$sha.Dispose();$input.Dispose()}
                    if($hash -ne $file.sha256){throw "Invalid ZIP entry: $($file.path)"}
                }
            } finally {$inner.Dispose();$stream.Dispose()}
        } else {
            foreach ($file in $web.files) {
                if ($hashes[$webPrefix+$file.path] -ne $file.sha256) { throw "Invalid packaged Web file: $($file.path)" }
            }
            if (@($hashes.Keys | Where-Object { $_.StartsWith($webPrefix) }).Count -ne $web.files.Count+1) { throw 'Stale packaged Web files' }
        }
        return [pscustomobject]@{name=$Name;hashes=$hashes;fileCount=$hashes.Count;webCommit=$web.webCommit;resourceSha256=$web.resourceSha256;version="$($version.version)+$($version.buildNumber)";architecture=$version.architecture}
    } finally { $archive.Dispose() }
}
$cold=Read-Payload 'cold'; $warm=Read-Payload 'warm'; $fast=Read-Payload 'fast'
foreach ($payload in @($warm,$fast)) {
    if ($payload.webCommit -ne $cold.webCommit -or $payload.resourceSha256 -ne $cold.resourceSha256 -or $payload.version -ne $cold.version -or $payload.architecture -ne $cold.architecture) { throw 'Benchmark package identities differ' }
}
$coldDifferences=@($cold.hashes.Keys | Where-Object {$cold.hashes[$_] -ne $warm.hashes[$_]})
$fastDifferences=@($warm.hashes.Keys | Where-Object {$warm.hashes[$_] -ne $fast.hashes[$_]})
if ($warm.fileCount -ne $cold.fileCount -or $fast.fileCount -ne $warm.fileCount -or $fastDifferences.Count) { throw 'Repackaged payload content differs' }
@{passed=$true;fileCount=$cold.fileCount;webCommit=$cold.webCommit;resourceSha256=$cold.resourceSha256;version=$cold.version;architecture=$cold.architecture;
    coldWarmByteIdentical=($coldDifferences.Count -eq 0);coldWarmDifferences=$coldDifferences;warmFastByteIdentical=$true} |
    ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $Directory 'payload-verification.json') -Encoding utf8
Write-Host "Verified all Web file digests and identities in three ZIPs ($($cold.fileCount) files each); warm/fast payloads are byte-identical."
