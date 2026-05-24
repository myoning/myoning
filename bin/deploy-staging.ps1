#!/usr/bin/env pwsh
# Staging web deploy for Windows. The companion of bin/deploy-web (prod),
# adapted for the staging environment and the Windows toolchain.
#
# Why this exists separately from deploy-web:
#   - builds against the STAGING api (api-staging.myoning.com), where the
#     fictitious showcase stores live;
#   - Windows has no rsync, so it ships the bundle with tar-over-ssh and
#     extracts *over* the web root (never deletes /uploads);
#   - injects a per-build cache-bust query (?v=<epoch>) into the entry
#     scripts. index.html is served no-store, so the always-fresh index
#     points the browser at brand-new ?v= URLs each deploy -> the browser
#     can't have them cached -> it fetches fresh WITHOUT a hard refresh.
#     This is the "the user never hard-refreshes" guarantee (see CLAUDE.md).
#
# Secrets come from ~/.myoning/secrets.env (CLOUDFLARE_API_TOKEN, ZONE_ID).

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$VPS = 'root@<VPS_IP>'
$WEB_ROOT = '/var/www/myoning-staging-app'
$API = 'https://api-staging.myoning.com'

function Step($msg) { Write-Host "-> $msg" -ForegroundColor Cyan }

Step 'flutter analyze (no warnings allowed)'
flutter analyze --no-fatal-infos
if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed' }

Step "flutter build web (API_BASE_URL=$API)"
flutter build web --release --pwa-strategy=none --dart-define=API_BASE_URL=$API
if ($LASTEXITCODE -ne 0) { throw 'flutter build web failed' }

Step 'cache-bust entry scripts (?v=<build>) so deploys land without a hard refresh'
$bid = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$enc = New-Object System.Text.UTF8Encoding($false)  # no BOM
$idxPath = (Resolve-Path 'build/web/index.html').Path
$idx = [IO.File]::ReadAllText($idxPath) -replace 'src="flutter_bootstrap\.js"', "src=`"flutter_bootstrap.js?v=$bid`""
[IO.File]::WriteAllText($idxPath, $idx, $enc)
$bsPath = (Resolve-Path 'build/web/flutter_bootstrap.js').Path
$bs = [IO.File]::ReadAllText($bsPath) -replace '"mainJsPath":"main\.dart\.js"', "`"mainJsPath`":`"main.dart.js?v=$bid`""
[IO.File]::WriteAllText($bsPath, $bs, $enc)
if ($idx -notmatch 'flutter_bootstrap\.js\?v=' -or $bs -notmatch 'main\.dart\.js\?v=') {
  throw 'cache-bust injection did not match — Flutter output format may have changed'
}
Write-Host "   build id = $bid"

Step 'install kill-switch service worker'
Copy-Item web/sw_kill_switch.js build/web/flutter_service_worker.js -Force

Step "package + upload + extract over $WEB_ROOT (preserving /uploads)"
tar -czf build/web.tgz -C build/web .
if ($LASTEXITCODE -ne 0) { throw 'tar failed' }
scp build/web.tgz "${VPS}:/tmp/myoning-staging-web.tgz"
if ($LASTEXITCODE -ne 0) { throw 'scp failed' }
ssh $VPS "cd $WEB_ROOT && tar -xzf /tmp/myoning-staging-web.tgz && chown -R www-data:www-data $WEB_ROOT && rm -f /tmp/myoning-staging-web.tgz"
if ($LASTEXITCODE -ne 0) { throw 'remote extract failed' }
Remove-Item build/web.tgz -Force

Step 'purge Cloudflare (staging navigation docs; ?v= assets are new URLs + no-store)'
$cfg = @{}
Get-Content "$HOME/.myoning/secrets.env" | ForEach-Object {
  if ($_ -match '^\s*(?:export\s+)?([A-Za-z_]+)=(.*)$') { $cfg[$matches[1]] = $matches[2].Trim().Trim('"') }
}
$body = @{ files = @(
    'https://staging.myoning.com/',
    'https://staging.myoning.com/index.html',
    'https://staging.myoning.com/flutter_service_worker.js',
    'https://staging.myoning.com/version.json'
  ) } | ConvertTo-Json
Invoke-RestMethod -Method Post `
  -Uri "https://api.cloudflare.com/client/v4/zones/$($cfg['CLOUDFLARE_ZONE_ID'])/purge_cache" `
  -Headers @{ Authorization = "Bearer $($cfg['CLOUDFLARE_API_TOKEN'])" } `
  -ContentType 'application/json' -Body $body | Out-Null

Write-Host "OK staging deployed: https://staging.myoning.com (build $bid)" -ForegroundColor Green
