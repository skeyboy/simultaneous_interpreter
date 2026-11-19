# Jenkins on Windows ARM64 may leave native descendants after cancellation.
# Terminate only driver processes recorded by this particular workspace, with
# a matching creation time, and their descendants. No filesystem cleanup here.
$ErrorActionPreference = 'Stop'
$files = @(Get-ChildItem "$env:WORKSPACE/.ci-processes/*.json" -ErrorAction SilentlyContinue)
$processes = @(Get-CimInstance Win32_Process)
foreach ($file in $files) {
    $record = Get-Content $file.FullName -Raw | ConvertFrom-Json
    $root = $processes | Where-Object ProcessId -eq $record.id
    if (-not $root -or $root.Name -ne 'pwsh.exe' -or $root.CommandLine -notmatch '-File.+tool[/\\]jenkins[/\\](build|child)\.ps1') { continue }
    $difference = [Math]::Abs(($root.CreationDate.ToUniversalTime() - [DateTime]::Parse($record.started).ToUniversalTime()).TotalSeconds)
    if ($difference -gt 1) { continue }
    $ids = [Collections.Generic.List[int]]::new()
    $ids.Add([int]$root.ProcessId)
    for ($index=0; $index -lt $ids.Count; $index++) {
        foreach ($child in $processes) {
            if ($child.ParentProcessId -eq $ids[$index] -and -not $ids.Contains([int]$child.ProcessId)) { $ids.Add([int]$child.ProcessId) }
        }
    }
    for ($index=$ids.Count-1; $index -ge 0; $index--) { Stop-Process -Id $ids[$index] -ErrorAction SilentlyContinue }
    Write-Host "Stopped recorded $($record.phase) process tree."
}
