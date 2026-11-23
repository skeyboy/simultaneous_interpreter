$ErrorActionPreference = 'Stop'
if ($env:SI_BUILD_STATUS -ne 'SUCCESS' -and $env:SI_NOTIFY_FAILURES -ne 'true') {
    Write-Host 'Failure/abort notification skipped during development validation.'
    return
}
. (Join-Path $PSScriptRoot 'public_url.ps1')
if (-not $env:LARK_BUILD_WEBHOOK) { throw 'LARK_BUILD_WEBHOOK credential is missing.' }
$publicBase = Resolve-SiPublicBaseUrl
$buildUrl = ConvertTo-SiPublicUrl -Url $env:BUILD_URL -BaseUrl $publicBase
$recordPath = Join-Path $env:WORKSPACE 'build-record.json'
$record = if (Test-Path $recordPath) { Get-Content $recordPath -Raw | ConvertFrom-Json } else { $null }
$success = $env:SI_BUILD_STATUS -eq 'SUCCESS'
$ossRequested = $env:SI_UPLOAD_OSS -eq 'true'
$ossReportPath = Join-Path $env:WORKSPACE 'artifacts/oss-upload.json'
if ($success -and $ossRequested) {
    $ossReport = Get-Content $ossReportPath -Raw | ConvertFrom-Json
    if ($ossReport.status -ne 'SUCCESS' -or $ossReport.publicUrl -ne 'https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe') {
        throw 'OSS upload receipt missing or invalid; success notification blocked.'
    }
}
$lines = @("**状态：$env:SI_BUILD_STATUS**", "[构建记录]($buildUrl)")
if ($success -and $ossRequested) {
    $lines += '[OSS 下载安装包](https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe)'
}
if ($success) {
    if (-not $env:JENKINS_LOGIN_USERNAME -or -not $env:JENKINS_LOGIN_PASSWORD) { throw 'Requested Jenkins login notification credential is missing.' }
    $lines += @("[Jenkins 登录]($publicBase)","登录账号：$env:JENKINS_LOGIN_USERNAME","登录密码：$env:JENKINS_LOGIN_PASSWORD")
}
if ($record) {
    $lines += @("应用版本：$($record.fullVersion)","应用模式：$($record.buildMode)","Web 分支：$($record.webBranch)",
        "Web script：$($record.npmScript.name)","Web 环境：$($record.npmScript.viteMode)",
        "Web 提交：[$($record.webCommit)](https://github.com/ttsszzyy/conference-translation-control/commit/$($record.webCommit))",
        "当前仓库提交：[$($record.appCommit)](https://github.com/skeyboy/simultaneous_interpreter/commit/$($record.appCommit))",
        "目标架构：$($record.architecture)",'启动方式：内置 assets')
    if ($success) {
        $installers = @($record.artifacts | Where-Object name -like '*-setup.exe')
        foreach ($item in $installers) {
            $download = "$($publicBase)downloads/$($record.buildId)/$([Uri]::EscapeDataString($item.name))"
            $lines += "[下载 $($item.name)]($download)"
        }
    }
}
$body = @{msg_type='interactive';card=@{header=@{title=@{tag='plain_text';content='译员同传 · Jenkins 打包验证'};template=$(if($success){'green'}else{'red'})};elements=@(@{tag='div';text=@{tag='lark_md';content=($lines -join "`n")}})}} | ConvertTo-Json -Depth 10
for ($attempt=1; $attempt -le 3; $attempt++) {
    try {
        $response = Invoke-RestMethod -Uri $env:LARK_BUILD_WEBHOOK -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 30
        $accepted = ($response.PSObject.Properties['code'] -and $response.code -eq 0) -or ($response.PSObject.Properties['StatusCode'] -and $response.StatusCode -eq 0)
        if (-not $accepted) { throw 'Lark rejected build notification.' }
        Write-Host 'Lark notification sent.'
        return
    } catch {
        if ($attempt -eq 3) { throw 'Lark notification failed after three attempts; package build is retained.' }
        Start-Sleep -Seconds (2 * $attempt)
    }
}
