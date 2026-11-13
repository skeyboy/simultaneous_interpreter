$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/inno_setup.ps1')
$testState = @{ Version = [version]'6.7.1'; Calls = 0; Fail = $false; MissingAfterInstall = $false }
function Find-CompatibleInnoSetup {
    param([version]$MinimumVersion)
    if ($testState.Version -and $testState.Version -ge $MinimumVersion) { return 'C:/test/Inno Setup/ISCC.exe' }
    return $null
}
function choco {
    $testState.Calls++
    if (($args -join ' ') -ne 'upgrade innosetup --yes --no-progress') { throw 'Unexpected Chocolatey arguments (no version pin/downgrade allowed).' }
    $global:LASTEXITCODE = if ($testState.Fail) { 1 } else { 0 }
    if (-not $testState.MissingAfterInstall) { $testState.Version = [version]'6.7.1' }
}
function Assert($condition, [string]$message) { if (-not $condition) { throw $message } }
$compiler = Ensure-CompatibleInnoSetup
Assert ($compiler -and $testState.Calls -eq 0) 'Existing 6.7.1 must not invoke Chocolatey.'
$testState.Version = [version]'7.1.1'
Ensure-CompatibleInnoSetup | Out-Null
Assert ($testState.Calls -eq 0) 'Existing newer major version must be reused.'
$testState.Version = $null
Ensure-CompatibleInnoSetup | Out-Null
Assert ($testState.Calls -eq 1) 'Missing compiler must be installed once.'
$testState.Version = [version]'6.2.0'
Ensure-CompatibleInnoSetup | Out-Null
Assert ($testState.Calls -eq 2) 'Old compiler must be upgraded.'
$testState.Version = $null
$testState.Fail = $true
$rejected = $false
try { Ensure-CompatibleInnoSetup | Out-Null } catch { $rejected = $true }
Assert $rejected 'Chocolatey failure must fail the step.'
$testState.Fail = $false
$testState.Version = $null
$testState.MissingAfterInstall = $true
$rejected = $false
try { Ensure-CompatibleInnoSetup | Out-Null } catch { $rejected = $true }
Assert $rejected 'Successful installer without usable compiler must fail.'
Write-Output 'Inno Setup provisioning: reuse 6.7.1/7.x, missing/old install, installer failure and post-install validation passed.'
