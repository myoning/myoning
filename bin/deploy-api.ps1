#!/usr/bin/env pwsh
# Phoenix LiveView deploy (staging | prod) — Windows-native, tar-over-ssh.
#
#   ./bin/deploy-api.ps1 staging
#   ./bin/deploy-api.ps1 prod
#   ./bin/deploy-api.ps1 prod -SkipTests   # only if the suite just ran
#
# Why tar-over-ssh: Windows has no rsync, and the release must be BUILT ON
# THE VPS so the Erlang/OTP version matches the runtime. Steps:
#   1. mix test inside the dockerized test env (fail-fast; -SkipTests skips)
#   2. tar the api/ source (no _build/deps/.env*/uploads/built assets)
#   3. scp + extract over the remote source dir (env file is never touched)
#   4. remote: deps.get -> assets.deploy -> ecto.migrate -> release -> restart
#   5. smoke /health over the public URL
#
# Secrets live only on the VPS (.env.staging / .env.prod). The staging-only
# flags (ALLOW_DEV_LOGIN, ALLOW_FREE_UPGRADE, WA_OVERRIDE_PHONE) must never
# be set in .env.prod — this script never writes env files at all.

param(
  [Parameter(Mandatory = $true)][ValidateSet('staging', 'prod')][string]$Target,
  [switch]$SkipTests
)

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$VPS = 'root@<VPS_IP>'

if ($Target -eq 'prod') {
  $AppDir = '/opt/myoning-storefront-api/source'
  $Service = 'myoning-storefront-api.service'
  $EnvFile = '.env.prod'
  $HealthUrl = 'https://myoning.com/health'
} else {
  $AppDir = '/opt/myoning-staging-api/api'
  $Service = 'myoning-staging-api.service'
  $EnvFile = '.env.staging'
  $HealthUrl = 'https://staging.myoning.com/health'
}

function Step($msg) { Write-Host "-> $msg" -ForegroundColor Cyan }

if (-not $SkipTests) {
  Step 'mix test (dockerized; gate before any deploy)'
  docker compose -f api/compose.yaml up -d | Out-Null
  docker compose -f api/compose.yaml exec -T test mix test
  if ($LASTEXITCODE -ne 0) { throw 'mix test failed - deploy aborted' }
}

Step "package api/ (source only)"
$tarball = Join-Path $env:TEMP 'myoning-api-deploy.tgz'
if (Test-Path $tarball) { Remove-Item $tarball -Force }
tar -czf $tarball -C api `
  --exclude='./_build' --exclude='./deps' --exclude='./.git' `
  --exclude='./.elixir_ls' --exclude='./erl_crash.dump' --exclude='./.env*' `
  --exclude='./priv/static/uploads' --exclude='./priv/static/assets' .
if ($LASTEXITCODE -ne 0) { throw 'tar failed' }

Step "upload to $VPS"
scp $tarball "${VPS}:/tmp/myoning-api-deploy.tgz"
if ($LASTEXITCODE -ne 0) { throw 'scp failed' }
Remove-Item $tarball -Force

Step "build release on the VPS ($Target) + restart $Service"
$remote = @"
set -e
cd $AppDir
tar -xzf /tmp/myoning-api-deploy.tgz && rm -f /tmp/myoning-api-deploy.tgz
set -a && source $EnvFile && set +a
export MIX_ENV=prod
mix deps.get --only prod >/dev/null
mix assets.deploy >/dev/null
mix ecto.migrate
mix release --overwrite >/dev/null
systemctl restart $Service
sleep 3
systemctl is-active $Service
"@
ssh $VPS $remote
if ($LASTEXITCODE -ne 0) { throw 'remote build/restart failed' }

Step "smoke $HealthUrl"
$health = Invoke-RestMethod -Uri $HealthUrl -TimeoutSec 15
if ($health.status -ne 'ok') { throw "health check returned: $($health | ConvertTo-Json -Compress)" }

Write-Host "OK $Target deployed ($($health.now))" -ForegroundColor Green
