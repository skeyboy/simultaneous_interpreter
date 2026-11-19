[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$InputsFile,
      [string]$IsccPath='C:/Program Files/Inno Setup 7/ISCC.exe',
      [string]$OutputDirectory='')
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).ProviderPath
$inputs=Get-Content -LiteralPath $InputsFile -Raw | ConvertFrom-Json
$buildMode=if($inputs.BuildMode){$inputs.BuildMode}else{'release'}
$stage=if($OutputDirectory){[IO.Path]::GetFullPath($OutputDirectory)}else{Join-Path ([IO.Path]::GetTempPath()) ('si-install-content-'+[Guid]::NewGuid().ToString('N'))}
if(Test-Path -LiteralPath $stage){throw 'Use a new isolated installer validation directory.'}
New-Item -ItemType Directory -Path $stage | Out-Null
$nativeArm=$env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64'
$arch=if($nativeArm){'arm64'}else{'x64'}
$expected=$inputs.Packages | Where-Object Architecture -eq $arch
$name='PnutsPayloadTest-'+[Guid]::NewGuid().ToString('N')
$template=Get-Content -LiteralPath (Join-Path $root 'tool/windows/installer.iss') -Raw
$template=$template.Replace('B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0',[Guid]::NewGuid().ToString())
$template=$template.Replace('50F8771A-88BB-4DCD-957F-7BDA23FB7214',[Guid]::NewGuid().ToString())
$title=[string][char]0x8BD1+[char]0x5458+[char]0x540C+[char]0x4F20
$template=$template.Replace('Simultaneous Interpreter',$name).Replace('譯員同傳',$name).Replace($title,$name).Replace('Programs\SimultaneousInterpreter',"Programs\$name")
$template=$template.Replace('#define ProductFolder "SimultaneousInterpreter"',"#define ProductFolder `"$name`"")
$template=$template.Replace('#define ProductFolder "SimultaneousInterpreterDebug"',"#define ProductFolder `"$name-Debug`"")
$script=Join-Path $stage 'installer.iss'
[IO.File]::WriteAllText($script,$template,[Text.UTF8Encoding]::new($true))
$bootstrapper=Join-Path (Split-Path $inputs.Compression.include -Parent) 'MicrosoftEdgeWebview2Setup.exe'
$install=Join-Path $stage 'app'
$compilerLog=Join-Path $stage 'compile.log'
& $IsccPath /Qp "/DAppVersion=$($expected.Version)" "/DBuildNumber=$($expected.BuildNumber)" '/DTargetArchitecture=universal' `
    "/DCompressionMethod=$($inputs.Compression.method)" `
    "/DBuildMode=$buildMode" `
    "/DUniversalFilesInclude=$($inputs.Compression.include)" "/DAppIconSource=$root/apps/desktop/windows/runner/resources/app_icon.ico" `
    "/DOutputDir=$stage" '/DPackageName=payload-test' "/DWebViewBootstrapper=$bootstrapper" $script *> $compilerLog
if($LASTEXITCODE -ne 0){Get-Content $compilerLog -Tail 20;throw 'Test installer compilation failed'}
try {
    $process=Start-Process -FilePath (Join-Path $stage 'payload-test-setup.exe') -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',"/DIR=`"$install`"","/LOG=`"$stage/install.log`"") -WindowStyle Hidden -PassThru
    if(-not $process.WaitForExit(60000) -or $process.ExitCode -ne 0){throw "Installation failed: $stage"}
    $selected=Join-Path $install "bin/$arch"
    $original=$expected.Bundle
    $expectedFiles=@(Get-ChildItem -LiteralPath $original -Recurse -File)
    $actualFiles=@(Get-ChildItem -LiteralPath $selected -Recurse -File)
    if($expectedFiles.Count -ne $actualFiles.Count){throw 'Installed file set differs from input'}
    foreach($file in $expectedFiles){
        $relative=$file.FullName.Substring($original.Length+1)
        if((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath (Join-Path $selected $relative)).Hash){throw "Installed content mismatch: $relative"}
    }
    $other=if($arch -eq 'arm64'){'x64'}else{'arm64'}
    if(Test-Path -LiteralPath (Join-Path $install "bin/$other")){throw 'Unselected architecture was installed'}
    @{passed=$true;buildMode=$buildMode;architecture=$arch;verifiedFiles=$expectedFiles.Count;byteIdentical=$true;onlySelectedArchitecture=$true} |
        ConvertTo-Json | Set-Content -LiteralPath (Join-Path $stage 'report.json') -Encoding utf8
    Get-Content -LiteralPath (Join-Path $stage 'report.json')
    Write-Output "Report: $stage"
} finally {
    $uninstaller=Join-Path $install 'unins000.exe'
    if(Test-Path -LiteralPath $uninstaller){
        $cleanup=Start-Process -FilePath $uninstaller -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -WindowStyle Hidden -PassThru
        if(-not $cleanup.WaitForExit(60000) -or $cleanup.ExitCode -ne 0){Write-Warning "Isolated installer test cleanup incomplete: $stage"}
    }
}
