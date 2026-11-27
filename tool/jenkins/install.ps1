[CmdletBinding()]
param(
    [string]$InstallRoot = 'C:\si-jenkins',
    [int]$Port = 18080,
    [string]$JenkinsVersion = '2.580.2',
    [string]$NativeFlutter = '',
    [string]$X64Flutter = '',
    [string]$LarkWebhook = '',
    [string]$PublicBaseUrl = '',
    [string]$ListenAddress = '0.0.0.0',
    [string]$GitProxy = '',
    [string]$PowerShellPath = '',
    [ValidateRange(1,4)][int]$Executors = 2,
    [ValidateRange(0,8)][int]$MsvcParallelism = 0,
    [switch]$SkipDownloads,
    [switch]$SkipCatalogRefresh,
    [switch]$RegisterStartup,
    [switch]$NotifyFailures
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'public_url.ps1')
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
if ($InstallRoot -notmatch '^[A-Za-z]:\\[A-Za-z0-9_\\-]+$') { throw 'Use a short local installation path without spaces.' }
New-Item -ItemType Directory -Force "$InstallRoot/downloads","$InstallRoot/home/init.groovy.d","$InstallRoot/private","$InstallRoot/pipeline","$InstallRoot/records" | Out-Null
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
& icacls.exe "$InstallRoot/private" /inheritance:r /grant:r "*${identity}:(OI)(CI)F" '*S-1-5-18:(OI)(CI)F' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Could not restrict private credential directory.' }
if (-not $SkipDownloads) {
    Invoke-WebRequest "https://get.jenkins.io/war-stable/$JenkinsVersion/jenkins.war" -OutFile "$InstallRoot/downloads/jenkins.war"
    Invoke-WebRequest "https://get.jenkins.io/war-stable/$JenkinsVersion/jenkins.war.sha256" -OutFile "$InstallRoot/downloads/jenkins.war.sha256"
}
$expected = ((Get-Content "$InstallRoot/downloads/jenkins.war.sha256" -Raw).Trim() -split '\s+')[0]
if ((Get-FileHash "$InstallRoot/downloads/jenkins.war" -Algorithm SHA256).Hash -ne $expected) { throw 'Jenkins WAR checksum mismatch.' }
if (-not (Get-ChildItem "$InstallRoot/home/plugins/*.jpi" -ErrorAction SilentlyContinue)) {
    throw 'Install plugins with download-plugins.cjs before starting Jenkins.'
}
if (-not $NativeFlutter) { $NativeFlutter = Split-Path (Split-Path (Get-Command flutter).Source -Parent) -Parent }
$nativeArch = if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } else { 'x64' }
if(-not $MsvcParallelism){$MsvcParallelism=if($Executors -gt 1){1}else{2}}
$architectures = @($nativeArch)
if ($nativeArch -eq 'arm64' -and $X64Flutter) { $architectures = @('universal','arm64','x64') }
$sdkRoots=@{};$sdkRoots[$nativeArch]=$NativeFlutter
if($nativeArch -eq 'arm64' -and $X64Flutter){$sdkRoots.x64=$X64Flutter}
$sdkRoots|ConvertTo-Json|Set-Content "$InstallRoot/sdk-registration.json" -Encoding utf8
try {
    & node "$root/tool/jenkins/sdk.cjs" register "$root/config/build-environment.json" "$InstallRoot/sdk-registration.json" "$InstallRoot/sdk-registry.json"
    if($LASTEXITCODE -ne 0){throw 'SDK registration failed; installation stopped.'}
} finally {Remove-Item "$InstallRoot/sdk-registration.json" -ErrorAction SilentlyContinue}
Copy-Item "$root/Jenkinsfile" "$InstallRoot/pipeline/Jenkinsfile" -Force
Copy-Item "$root/tool" "$InstallRoot/pipeline" -Recurse -Force
Copy-Item "$root/config" "$InstallRoot/pipeline" -Recurse -Force
$hashInput = Get-ChildItem "$InstallRoot/pipeline" -Recurse -File | Sort-Object FullName | ForEach-Object { "$($_.FullName.Substring($InstallRoot.Length)):$((Get-FileHash $_.FullName -Algorithm SHA256).Hash)" }
$revision = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes(($hashInput -join "`n")))).ToLowerInvariant()
$pipelineSnapshot = "$InstallRoot/snapshots/$revision"
if (-not (Test-Path $pipelineSnapshot)) {
    New-Item -ItemType Directory -Force $pipelineSnapshot | Out-Null
    Copy-Item "$InstallRoot/pipeline/*" $pipelineSnapshot -Recurse -Force
}
if(-not $PowerShellPath -and (Test-Path "$InstallRoot/tools/powershell-current.txt")){$PowerShellPath=(Get-Content "$InstallRoot/tools/powershell-current.txt" -Raw).Trim()}
if(-not $PowerShellPath){$PowerShellPath=(Get-Command pwsh).Source}
if(-not (Test-Path $PowerShellPath)){throw 'PowerShell executable missing.'}
$environment = @{
    SI_CI_ROOT=$pipelineSnapshot;SI_PIPELINE_REVISION=$revision;SI_NATIVE_ARCH=$nativeArch;SI_NATIVE_FLUTTER=$NativeFlutter;SI_X64_FLUTTER=$X64Flutter
    SI_RECORDS="$InstallRoot/records";SI_CACHE="$InstallRoot/cache";SI_APP_REPOSITORY='https://github.com/skeyboy/simultaneous_interpreter.git'
    SI_WEB_REPOSITORY='https://github.com/ttsszzyy/conference-translation-control.git';SI_CATALOG="$InstallRoot/catalog.json";SI_CATALOG_GIT="$InstallRoot/catalog.git"
    SI_PWSH=$PowerShellPath
    SI_SDK_REGISTRY="$InstallRoot/sdk-registry.json"
    SI_PUBLIC_BASE_URL=$PublicBaseUrl;SI_CONTROLLER_URL="http://localhost:$Port/"
    SI_APP_REFERENCE="$InstallRoot/app-reference.git"
    SI_NOTIFY_FAILURES=$NotifyFailures.IsPresent.ToString().ToLowerInvariant()
    SI_GIT_PROXY=$GitProxy
    SI_VERSION_STATE=(Join-Path $env:LOCALAPPDATA 'SimultaneousInterpreter/packaging')
    SI_NATIVE_CACHE='C:\sj\n';SI_MSVC_PARALLELISM=[string]$MsvcParallelism
}
if ($GitProxy) {
    $proxyUri = [Uri]$GitProxy
    if ($proxyUri.Scheme -notin 'http','https' -or $proxyUri.UserInfo) { throw 'Use an HTTP(S) proxy URL without embedded credentials.' }
    $environment.HTTP_PROXY=$GitProxy
    $environment.HTTPS_PROXY=$GitProxy
    $environment.NO_PROXY='localhost,127.0.0.1,::1'
}
if (-not (Test-Path $environment.SI_APP_REFERENCE)) {
    & git -c safe.directory='*' clone --bare --single-branch --no-hardlinks $root $environment.SI_APP_REFERENCE
    if ($LASTEXITCODE -ne 0) { throw 'Could not seed the local application reference repository.' }
}
& git -C $environment.SI_APP_REFERENCE remote set-url origin $environment.SI_APP_REPOSITORY
if ($LASTEXITCODE -ne 0) { throw 'Could not configure the application cache origin.' }
$publicUrl = Resolve-SiPublicBaseUrl -ConfiguredUrl $PublicBaseUrl -ControllerUrl "http://localhost:$Port/"
@{port=$Port;url="http://localhost:$Port/";publicUrl=$publicUrl;listenAddress=$ListenAddress;java=(Get-Command java).Source;agentRoot='C:\sj';executors=$Executors;pipelineRoot=$pipelineSnapshot;catalog="$InstallRoot/catalog.json";architectures=$architectures;environment=$environment;jenkinsVersion=$JenkinsVersion} |
    ConvertTo-Json -Depth 6 | Set-Content "$InstallRoot/installation.json" -Encoding utf8
if (-not (Test-Path "$InstallRoot/private/bootstrap.json")) {
    $password = [Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24))
    @{username='si-admin';password=$password;larkWebhook=$LarkWebhook} | ConvertTo-Json | Set-Content "$InstallRoot/private/bootstrap.json" -Encoding utf8
}
$login = Get-Content "$InstallRoot/private/bootstrap.json" -Raw | ConvertFrom-Json
@("URL: http://localhost:$Port/", "Username: $($login.username)", "Password: $($login.password)") | Set-Content "$InstallRoot/private/login.txt" -Encoding utf8
Copy-Item "$root/tool/jenkins/bootstrap.groovy" "$InstallRoot/home/init.groovy.d/10-simultaneous-interpreter.groovy" -Force
$env:SI_WEB_REFERENCE = if (Test-Path "$root/web/conference-translation-control/.git") { (Resolve-Path "$root/web/conference-translation-control").ProviderPath } else { '' }
$env:SI_GIT_PROXY=$GitProxy
if (-not $SkipCatalogRefresh) {
    & node "$root/tool/jenkins/catalog.cjs" $environment.SI_WEB_REPOSITORY $environment.SI_CATALOG_GIT $environment.SI_CATALOG "$root/config/web-build.json"
    if ($LASTEXITCODE -ne 0) {
        if (-not (Test-Path $environment.SI_CATALOG)) { throw 'Initial Web catalog synchronization failed.' }
        Write-Warning 'Web refresh failed; preserving existing catalog. Run refresh-web-build-options to retry.'
    }
}
if (-not (Test-Path $environment.SI_CATALOG)) { throw 'Web catalog is missing.' }
if ($RegisterStartup -and -not (Test-Path "$InstallRoot/autostart-install-result.json")) {
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'Jenkins SI.lnk'))
    $shortcut.TargetPath = $environment.SI_PWSH
    $shortcut.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$InstallRoot/pipeline/tool/jenkins/start-all.ps1`" -InstallRoot `"$InstallRoot`""
    $shortcut.WorkingDirectory = $InstallRoot
    $shortcut.WindowStyle = 7
    $shortcut.Save()
}
& "$root/tool/jenkins/start.ps1" -InstallRoot $InstallRoot
Write-Host "Login details are stored in $InstallRoot/private/login.txt (not printed)."
