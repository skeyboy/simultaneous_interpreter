[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Bundle,[Parameter(Mandatory=$true)][string]$BaselineInstaller,[Parameter(Mandatory=$true)][double]$BaselineSeconds,[Parameter(Mandatory=$true)][string]$OutputDirectory)
$ErrorActionPreference='Stop'
$root=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
if(Test-Path $OutputDirectory){throw 'Use a new benchmark directory.'}
New-Item -ItemType Directory $OutputDirectory|Out-Null
. "$root/tool/windows/inno_setup.ps1"
. "$root/tool/windows/build_performance.ps1"
$compiler=Find-CompatibleInnoSetup
if(-not $compiler){throw 'Inno Setup is required.'}
$bootstrap=Get-CachedWebViewBootstrapper
$identity=Get-Content "$Bundle/package-version.json" -Raw|ConvertFrom-Json
$name='SiCompressionTest-'+[Guid]::NewGuid().ToString('N')
$template=Get-Content "$root/tool/windows/installer.iss" -Raw
$template=$template.Replace('B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0',[Guid]::NewGuid().ToString()).Replace('50F8771A-88BB-4DCD-957F-7BDA23FB7214',[Guid]::NewGuid().ToString())
$template=$template.Replace('SimultaneousInterpreterDebug',$name).Replace('SimultaneousInterpreter',$name).Replace('Simultaneous Interpreter',$name)
[IO.File]::WriteAllText("$OutputDirectory/installer.iss",$template,[Text.UTF8Encoding]::new($true))
Copy-Item "$root/apps/desktop/windows/runner/resources/app_icon.ico" "$OutputDirectory/app_icon.ico"
$watch=[Diagnostics.Stopwatch]::StartNew()
& $compiler /Qp '/DCompressionMethod=lzma2/fast' "/DAppVersion=$($identity.version)" "/DBuildNumber=$($identity.buildNumber)" "/DBuildMode=$($identity.buildMode)" "/DTargetArchitecture=$($identity.architecture)" `
    "/DSourceDir=$Bundle" "/DOutputDir=$OutputDirectory" '/DPackageName=compression-fast' "/DWebViewBootstrapper=$bootstrap" "/DAppIconSource=$OutputDirectory/app_icon.ico" "$OutputDirectory/installer.iss" *> "$OutputDirectory/compile.log"
if($LASTEXITCODE -ne 0){throw 'Fast compression benchmark failed.'}
$seconds=$watch.Elapsed.TotalSeconds
$install="$OutputDirectory/installed"
try{
    $process=Start-Process "$OutputDirectory/compression-fast-setup.exe" -ArgumentList @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART',"/DIR=`"$install`"","/LOG=`"$OutputDirectory/install.log`"") -WindowStyle Hidden -PassThru
    if(-not $process.WaitForExit(60000) -or $process.ExitCode -ne 0){throw 'Isolated benchmark installation failed.'}
    $files=@(Get-ChildItem $Bundle -Recurse -File)
    foreach($file in $files){
        $relative=$file.FullName.Substring($Bundle.TrimEnd('\','/').Length+1)
        if((Get-FileHash $file.FullName -Algorithm SHA256).Hash -ne (Get-FileHash (Join-Path $install $relative) -Algorithm SHA256).Hash){throw "Installed benchmark payload changed: $relative"}
    }
    @{passed=$true;scope='Same ARM64 Debug payload; isolated installer AppId';verifiedFiles=$files.Count;payloadByteIdentical=$true;baselineCompression='lzma2/ultra64';fastCompression='lzma2/fast';baselineSeconds=$BaselineSeconds;
      fastSeconds=[Math]::Round($seconds,3);savedPercent=[Math]::Round(100*(1-$seconds/$BaselineSeconds),2);baselineInstallerBytes=(Get-Item $BaselineInstaller).Length;fastInstallerBytes=(Get-Item "$OutputDirectory/compression-fast-setup.exe").Length}|
        ConvertTo-Json|Set-Content "$OutputDirectory/report.json" -Encoding utf8
    Get-Content "$OutputDirectory/report.json"
}finally{
    if(Test-Path "$install/unins000.exe"){
        $process=Start-Process "$install/unins000.exe" -ArgumentList '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART' -WindowStyle Hidden -PassThru
        if(-not $process.WaitForExit(60000) -or $process.ExitCode -ne 0){Write-Warning 'Isolated benchmark uninstallation needs attention.'}
    }
}
