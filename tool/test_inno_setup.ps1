$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'windows/inno_setup.ps1')
function Assert($condition, [string]$message) { if (-not $condition) { throw $message } }
# An unattended packaging invocation must never silently target the build PC.
# Fail during parameter binding, before allocating a build or invoking Flutter.
$packagingScript = Join-Path $PSScriptRoot 'package_windows.ps1'
$previousErrorAction = $ErrorActionPreference
$previousBindingScript = $env:SI_PACKAGE_BINDING_TEST_SCRIPT
try {
    # Windows PowerShell 5.1 wraps native stderr in nonterminating errors.
    $ErrorActionPreference = 'Continue'
    # Capture raw error fields, not the host formatter: Jenkins can wrap
    # "Architecture" across lines when the source path changes length.
    $env:SI_PACKAGE_BINDING_TEST_SCRIPT = $packagingScript
    $command = 'try { & $env:SI_PACKAGE_BINDING_TEST_SCRIPT -SkipBuild; exit 0 } catch { [Console]::WriteLine($_.FullyQualifiedErrorId); [Console]::WriteLine($_.Exception.Message); exit 1 }'
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $output = & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand $encoded 2>&1 | Out-String
} finally { $ErrorActionPreference = $previousErrorAction; $env:SI_PACKAGE_BINDING_TEST_SCRIPT = $previousBindingScript }
Assert ($LASTEXITCODE -ne 0 -and $output -match 'MissingMandatoryParameter' -and $output -match 'Architecture') 'Packaging without an explicit architecture must fail before building.'
# Exercise actual discovery/version parsing before mocking provisioning. This
# catches the zero-resource launcher and nonstandard install-path regression.
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('si-inno-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $fixture | Out-Null
$fakeCompiler = Join-Path $fixture 'ISCC.exe'
[IO.File]::WriteAllBytes($fakeCompiler, [byte[]]@())
try {
    $candidate = [pscustomobject]@{ Path = $fakeCompiler; RegisteredVersion = '6.7.1' }
    $detected = Find-CompatibleInnoSetup -Candidates @($candidate)
    Assert ($detected -eq $fakeCompiler) 'Registry version 6.7.1 must work with zeroed EXE resources.'
    $candidate.RegisteredVersion = '6.2.0'
    Assert (-not (Find-CompatibleInnoSetup -Candidates @($candidate))) 'Registry version below minimum must fail.'
    Assert (-not (Find-CompatibleInnoSetup -Candidates @([pscustomobject]@{Path = (Join-Path $fixture 'missing.exe'); RegisteredVersion = '6.7.1'}))) 'Registry version without actual executable must fail.'
} finally {
    Remove-Item -LiteralPath $fakeCompiler -Force
    Remove-Item -LiteralPath $fixture -Force
}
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
