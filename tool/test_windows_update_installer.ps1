# Run the real wizard with disposable product identities and tiny versioned PEs.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/windows/inno_setup.ps1"
$compiler = Ensure-CompatibleInnoSetup
$id = [guid]::NewGuid().ToString()
$stage = Join-Path $env:TEMP "si-update-$id"
$payload = Join-Path $stage 'payload'
New-Item -ItemType Directory -Path $payload | Out-Null
Copy-Item "$PSScriptRoot/windows/languages" $stage -Recurse
$template = [IO.File]::ReadAllText("$PSScriptRoot/windows/installer.iss")
$template = $template.Replace('B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0', $id)
$template = $template.Replace('Simultaneous Interpreter', "Test-$id").Replace('译员同传', "Test-$id").Replace('譯員同傳', "Test-$id")
$template = $template.Replace('if not HasWebView2 then begin', 'if False then begin')
[IO.File]::WriteAllText("$stage\installer.iss", $template, [Text.UTF8Encoding]::new($true))
[IO.File]::WriteAllText("$stage\MicrosoftEdgeWebview2Setup.exe", 'unused')
$prod = "$stage\prod"
$dev = "$stage\dev"
function New-TestInstaller([string]$Version, [int]$Build, [string]$Mode) {
    $name = "$Mode-$Version-$Build"
    $source = "[assembly:System.Reflection.AssemblyFileVersion(`"$Version.$Build`")] class Fixture {static void Main(){}}"
    [IO.File]::WriteAllText("$stage\test.cs", $source)
    Push-Location $stage
    try {
        & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe '/out:payload\simultaneous_interpreter.exe' test.cs | Out-Host
    } finally { Pop-Location }
    if ($LASTEXITCODE) { throw 'Failed to compile version fixture.' }
    [IO.File]::WriteAllText("$payload\update-environment.txt", $Mode)
    & $compiler /Q "/DAppVersion=$Version" "/DBuildNumber=$Build" "/DUpdateEnvironment=$Mode" '/DTargetArchitecture=universal' `
        "/DX64SourceDir=$payload" "/DArm64SourceDir=$payload" "/DOutputDir=$stage" "/DPackageName=$name" `
        "/DAppIconSource=$PSScriptRoot\..\apps\desktop\windows\runner\resources\app_icon.ico" `
        "/DWebViewBootstrapper=$stage\MicrosoftEdgeWebview2Setup.exe" "$stage\installer.iss" | Out-Host
    if ($LASTEXITCODE) { throw "Inno compilation failed for $name." }
    $exe = "$stage\$name-setup.exe"
    $info = [Diagnostics.FileVersionInfo]::GetVersionInfo($exe)
    if ($info.ProductName.TrimEnd() -cne "Test-$id [$Mode]") { throw "Wrong installer product: $($info.ProductName)" }
    return $exe
}
function Invoke-TestInstaller($Exe, $Directory, [bool]$Blocked = $false) {
    $log = Join-Path $stage "$([guid]::NewGuid()).log"
    $process = Start-Process -FilePath $Exe -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',"/DIR=`"$Directory`"","/LOG=`"$log`"") -PassThru
    if (!$process.WaitForExit(60000)) { throw "Timeout: $Exe" }
    if (($process.ExitCode -ne 0) -ne $Blocked -or ($Blocked -and !(Select-String -Path $log -SimpleMatch 'Update blocked:'))) {
        Get-Content $log -Tail 30
        throw "Unexpected exit $($process.ExitCode) for $Exe (blocked=$Blocked)"
    }
    Write-Host "Verified $Exe -> $Directory blocked=$Blocked"
}
try {
    $low = New-TestInstaller '2.3.9' 99 production
    $high = New-TestInstaller '2.3.10' 2 production
    $earlier = New-TestInstaller '2.3.10' 1 production
    $next = New-TestInstaller '2.3.11' 1 production
    $development = New-TestInstaller '2.3.9' 1 development
    Invoke-TestInstaller $low $prod
    Invoke-TestInstaller $high $prod
    Invoke-TestInstaller $high $prod
    Invoke-TestInstaller $low "$stage\alternate" $true
    Invoke-TestInstaller $earlier $prod $true
    Invoke-TestInstaller $development $prod $true
    Invoke-TestInstaller $development $dev
    Invoke-TestInstaller $next $prod
    foreach ($entry in @(@($prod, '2.3.11.1'), @($dev, '2.3.9.1'))) {
        $actual = [Diagnostics.FileVersionInfo]::GetVersionInfo("$($entry[0])/bin/x64/simultaneous_interpreter.exe")
        if ($actual.FileVersion -ne $entry[1]) { throw "Wrong installed version $($actual.FileVersion)" }
    }
} finally {
    foreach ($directory in @($prod, $dev, "$stage\alternate")) {
        if (Test-Path "$directory/unins000.exe") {
            Start-Process "$directory/unins000.exe" -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -Wait
        }
    }
}
