$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
# prepare_windows_debug requires a short local destination.
$fixture = Join-Path $env:SystemDrive ('si-as-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$source = Join-Path $fixture 'src'
$destination = Join-Path $fixture 'dst'
function global:flutter { $global:LASTEXITCODE = 0 }
function global:nuget { $global:LASTEXITCODE = 0 }
try {
    New-Item -ItemType Directory -Force -Path "$source/tool", "$source/apps/desktop", "$source/apps/desktop/assets/web/debug", "$destination/apps/desktop/assets/web/debug/static" | Out-Null
    foreach ($name in @('prepare_windows_debug.ps1','build_web.ps1','web_assets.cjs','web_zip.cjs','web_build_cache.cjs','web_script_policy.cjs','network_retry.cjs')) {
        Copy-Item -LiteralPath "$root/tool/$name" -Destination "$source/tool/$name"
    }
    [IO.File]::WriteAllText("$source/apps/desktop/pubspec.yaml", "name: fixture`n")
    & git -C $source init --quiet
    & git -C $source add .
    & git -C $source -c user.name=Fixture -c user.email=fixture@example.invalid commit --quiet -m fixture
    if ($LASTEXITCODE -ne 0) { throw 'Fixture Git initialization failed' }
    [IO.File]::WriteAllText("$destination/apps/desktop/assets/web/debug/static/obsolete.js", 'old')
    [IO.File]::WriteAllText("$destination/apps/desktop/assets/web/debug/old-version.zip", 'old archive')
    [IO.File]::WriteAllText("$source/apps/desktop/assets/web/debug/index.html", '<html>new bundle</html>')
    $env:SI_ASSET_FIXTURE = $source
    & node -e 'const fs=require("fs"),p=require("path"),r=process.env.SI_ASSET_FIXTURE;const {tree}=require(p.join(r,"tool/web_assets.cjs"));const d=p.join(r,"apps/desktop/assets/web/debug");fs.writeFileSync(p.join(d,"web-build.json"),JSON.stringify({schemaVersion:1,appMode:"debug",entryPath:"/interpreter",runtimeProfile:"interpreter-development",webCommit:"a".repeat(40),...tree(d)}));'
    if ($LASTEXITCODE -ne 0) { throw 'Fixture manifest creation failed' }
    & "$source/tool/prepare_windows_debug.ps1" -Destination $destination
    & node "$root/tool/web_assets.cjs" verify --mode debug --artifact "$destination/apps/desktop/assets/web/debug"
    if ($LASTEXITCODE -ne 0) { throw 'Copied bundle validation failed' }
    if (Test-Path -LiteralPath "$destination/apps/desktop/assets/web/debug/static/obsolete.js") { throw 'Stale chunk survived preparation' }
    if (Test-Path -LiteralPath "$destination/apps/desktop/assets/web/debug/old-version.zip") { throw 'Old ZIP survived preparation' }
    if (-not (Test-Path "$destination/apps/desktop/assets/web/debug/web.zip")) { throw 'ZIP was not copied' }
    if (Test-Path "$destination/apps/desktop/assets/web/debug/index.html") { throw 'Loose business assets survived ZIP installation' }
    Write-Host 'Debug preparation replaces business resources and removes stale chunks.'
    # Existing artifacts must not cause explicit source selections to be ignored.
    Copy-Item -LiteralPath "$root/tool/run_windows.ps1" -Destination "$source/tool/run_windows.ps1"
    [IO.File]::WriteAllText("$source/tool/prepare_windows_debug.ps1", 'param($Destination)')
    [IO.File]::WriteAllText("$source/tool/build_web.ps1", 'param($Mode,$WebBranch,$WebCommit,$WebMode) [IO.File]::WriteAllText((Join-Path $PSScriptRoot "selected-branch.txt"),$WebBranch)')
    & "$source/tool/run_windows.ps1" -Destination $destination -WebBranch selected-branch -WebMode development
    if ((Get-Content -LiteralPath "$source/tool/selected-branch.txt" -Raw) -ne 'selected-branch') { throw 'Explicit branch was ignored because an artifact existed' }
    $rejected = $false
    try { & "$source/tool/run_windows.ps1" -Destination $destination -Demo -WebBranch selected-branch } catch { $rejected = $true }
    if (-not $rejected) { throw 'Demo silently ignored business build inputs' }
    Write-Host 'Explicit Web inputs trigger a build; incompatible Demo inputs are rejected.'
} finally {
    Remove-Item Env:SI_ASSET_FIXTURE -ErrorAction SilentlyContinue
    Remove-Item Function:flutter, Function:nuget -ErrorAction SilentlyContinue
    # Only the unique fixture created above is removed.
    if ($fixture -match '^[A-Za-z]:\\si-as-[0-9a-f]{8}$') { Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction SilentlyContinue }
}
