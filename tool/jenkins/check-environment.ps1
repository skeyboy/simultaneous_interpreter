[CmdletBinding()]
param([ValidateSet('main','child')][string]$Role='main',[string[]]$Architectures=@(),[string]$OutputDirectory="$env:WORKSPACE/environment",[string]$CiRoot=$env:SI_CI_ROOT)
$ErrorActionPreference='Stop'
. "$CiRoot/tool/jenkins/environment.ps1"
. "$CiRoot/tool/windows/package_preflight.ps1"
$policy=Get-Content "$CiRoot/config/build-environment.json" -Raw|ConvertFrom-Json
New-Item -ItemType Directory -Force $OutputDirectory|Out-Null
$checks=[Collections.Generic.List[object]]::new()
function Check([string]$Name,[scriptblock]$Action) {
    try {$detail=& $Action;$checks.Add(@{name=$Name;passed=$true;detail=$detail});Write-Host "[environment] PASS $Name"}
    catch {$checks.Add(@{name=$Name;passed=$false;error=$_.Exception.Message});Write-Host "[environment] FAIL ${Name}: $($_.Exception.Message)"}
}
function Tool([string]$Exe,[string[]]$Arguments) {
    $start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$Exe;$start.UseShellExecute=$false;$start.CreateNoWindow=$true
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    foreach($argument in $Arguments){$start.ArgumentList.Add($argument)}
    $p=[Diagnostics.Process]::Start($start);$stdout=$p.StandardOutput.ReadToEndAsync();$stderr=$p.StandardError.ReadToEndAsync()
    if(-not $p.WaitForExit(30000)){$p.Kill($true);throw "$Exe probe timed out"}
    if($p.ExitCode -ne 0){throw "$Exe probe failed (exit $($p.ExitCode))"}
    return ($stdout.Result+$stderr.Result).Trim()
}
Check 'PowerShell' {if($PSVersionTable.PSVersion.Major -lt 7){throw 'PowerShell 7+ required'};$PSVersionTable.PSVersion.ToString()}
Check 'Node' {$v=Tool (Get-Command node.exe).Source @('--version');if($v -notmatch "^v$($policy.nodeMajor)\."){throw "Expected Node $($policy.nodeMajor).x; found $v"};$v}
Check 'Git' {Tool (Get-Command git.exe).Source @('--version')}
if(-not $Architectures.Count){
    $Architectures=@($env:SI_NATIVE_ARCH)
    if($Role -eq 'main') {
        $requested=if($env:TARGET_ARCH -eq 'universal'){@('x64','arm64')}else{@($env:TARGET_ARCH)}
        foreach($arch in $requested){
            if($arch -and $arch -notin $Architectures -and ($env:NODE_LABELS -split ' ') -contains "windows-$arch"){$Architectures+= $arch}
        }
    }
}
Check 'Flutter/Dart SDK identities' {Invoke-SiSdkCheck $Architectures "$OutputDirectory/sdks.json" $CiRoot;'SDK identity and executable probes passed'}
if($Role -eq 'main') {
    Check 'Java' {$v=Tool (Get-Command java.exe).Source @('-version');if($v -notmatch 'version "(\d+)' -or [int]$Matches[1] -lt $policy.javaMinimumMajor){throw 'Java version below policy'};$v}
    Check 'npm' {$npm=Join-Path (Split-Path (Get-Command node.exe).Source) 'node_modules/npm/bin/npm-cli.js';$v=Tool (Get-Command node.exe).Source @($npm,'--version');if($v -notmatch "^$($policy.npmMajor)\."){throw "Expected npm $($policy.npmMajor).x; found $v"};$v}
    Check 'Inno Setup' {$compiler=Find-CompatibleInnoSetup;if(-not $compiler){throw 'Compatible Inno Setup 6.3+ required'};$compiler}
}
Check 'Visual Studio, C++/Windows SDK and VC runtimes' {
    $vs=Get-PackageVisualStudio
    foreach($arch in $Architectures){
        $null=Get-PackageRuntimeDirectory $vs $arch
        $probe=Join-Path $OutputDirectory "native-$arch";New-Item -ItemType Directory -Force $probe|Out-Null
        Invoke-PackageNativeProbe $vs $arch $probe
    }
    $vs
}
Check 'NuGet' {Get-PackageNuget}
Check 'Workspace write access and free space' {Test-PackageWritableDirectory $OutputDirectory;$drive=[IO.DriveInfo]::new([IO.Path]::GetPathRoot([IO.Path]::GetFullPath($OutputDirectory)));if($drive.AvailableFreeSpace -lt 8GB){throw 'At least 8 GiB free space required'};@{freeBytes=$drive.AvailableFreeSpace}}
$passed=@($checks|Where-Object {-not $_.passed}).Count -eq 0
@{schemaVersion=1;passed=$passed;role=$Role;node=$env:NODE_NAME;checkedAt=[DateTime]::UtcNow.ToString('o');checks=@($checks.ToArray());retryable=$false}|ConvertTo-Json -Depth 8|Set-Content "$OutputDirectory/report.json" -Encoding utf8
if(-not $passed){throw "Environment check failed; see $OutputDirectory/report.json. Correct configuration before rebuilding."}
