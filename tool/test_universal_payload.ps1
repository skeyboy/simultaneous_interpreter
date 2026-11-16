$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'windows/universal_payload.ps1')
$fixture=Join-Path ([IO.Path]::GetTempPath()) ('si-dedup-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path (Join-Path $fixture 'x64/data'),(Join-Path $fixture 'arm64/data') -Force | Out-Null
try {
    foreach($arch in @('x64','arm64')) {
        [IO.File]::WriteAllText((Join-Path $fixture "$arch/data/shared.txt"),'identical')
        [IO.File]::WriteAllText((Join-Path $fixture "$arch/runtime.dll"),$arch)
    }
    [IO.File]::WriteAllText((Join-Path $fixture 'arm64/data/alias.txt'),'identical')
    $include=Join-Path $fixture 'files.iss'
    $result=Write-UniversalPayloadInclude -X64Directory (Join-Path $fixture 'x64') -Arm64Directory (Join-Path $fixture 'arm64') -IncludePath $include
    if($result.fileCount -ne 5 -or $result.uniqueFileCount -ne 3){throw 'Deduplication counts are incorrect'}
    $shared=@($result.files | Where-Object {$_.path -like 'data\*'})
    if(@($shared.source | Sort-Object -Unique).Count -ne 1){throw 'Identical files did not share a canonical source'}
    $lines=Get-Content -LiteralPath $include
    if(@($lines | Where-Object {$_ -like '*Check: not IsArm64;*'}).Count -ne 2 -or @($lines | Where-Object {$_ -like '*Check: IsArm64;*'}).Count -ne 3){throw 'Architecture selection was not preserved'}
    foreach($item in $result.files){if((Get-FileHash -LiteralPath $item.source).Hash.ToLowerInvariant() -ne $item.sha256){throw 'Canonical content mismatch'}}
    Write-Output 'Universal payload: identical content, aliases, architecture-specific binaries and destination checks passed.'
} finally {
    $checked=[IO.Path]::GetFullPath($fixture)
    if(-not $checked.StartsWith([IO.Path]::GetTempPath(),[StringComparison]::OrdinalIgnoreCase) -or (Split-Path $checked -Leaf) -notlike 'si-dedup-*'){throw 'Unsafe fixture cleanup'}
    Remove-Item -LiteralPath $checked -Recurse -Force
}
