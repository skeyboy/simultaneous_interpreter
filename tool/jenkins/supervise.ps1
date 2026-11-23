[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][ValidateSet('controller','agent')][string]$Role,
    [string]$InstallRoot='C:\si-jenkins'
)
$ErrorActionPreference='Stop'
$mutex=[Threading.Mutex]::new($false,"Global\SiJenkins-$Role-supervisor")
$owned=$false
try {
    try {$owned=$mutex.WaitOne(0)} catch [Threading.AbandonedMutexException] {$owned=$true}
    if(-not $owned){return}
    while($true){
        try {
            $config=Get-Content "$InstallRoot/installation.json" -Raw|ConvertFrom-Json
            if($Role -eq 'agent'){
                $ready=$false
                try {$null=Invoke-WebRequest "$($config.url)login" -NoProxy -TimeoutSec 5;$ready=$true}catch{}
                if(-not $ready){Start-Sleep -Seconds 10;continue}
            }
            $script=if($Role -eq 'controller'){'start.ps1'}else{'start-agent.ps1'}
            & "$InstallRoot/pipeline/tool/jenkins/$script" -InstallRoot $InstallRoot
            $processId=[int](Get-Content "$InstallRoot/$Role.pid")
            $process=Get-Process -Id $processId -ErrorAction SilentlyContinue
            if($process){$process.WaitForExit()}
        }catch{
            # Do not persist command lines or credentials in supervisor logs.
            "{0} {1} startup/recovery failed ({2})" -f [DateTime]::UtcNow.ToString('o'),$Role,$_.Exception.GetType().Name|
                Add-Content "$InstallRoot/$Role-supervisor.log"
        }
        Start-Sleep -Seconds 10
    }
}finally{
    if($owned){$mutex.ReleaseMutex()}
    $mutex.Dispose()
}
