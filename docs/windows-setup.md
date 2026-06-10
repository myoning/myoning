# Continuing myoning on Windows

The app is Phoenix LiveView in `api/` (the Flutter tree is retired — tag
`flutter-final`). Windows is the primary machine: deploys are PowerShell
(`bin/deploy-api.ps1`, tar-over-ssh), and dev/test run inside Docker, so no
local Elixir/Erlang/Postgres install is needed.

This doc is the minimum to be productive again on a fresh Windows box.

## 1. One-time installs

- **Git for Windows** — comes with Git Bash (handy for ad-hoc ssh).
  <https://git-scm.com/download/win>
- **Docker Desktop** — runs the dev/test env (`api/compose.yaml`).
- **VS Code or Cursor** (editor of choice).
- **OpenSSH** (already built into Windows 10/11).

Optional:

- **GitHub CLI** (`gh`) for repo ops.
- **Flutter SDK** — only if you need to touch the retired legacy tree.

## 2. Clone the repo

```bash
# Make sure SSH is set up for github first — see section 3.
git clone git@github.com:myoning/myoning.git
cd myoning
docker compose -f api/compose.yaml up -d
```

## 3. SSH keys

Two SSH identities are needed:

- **GitHub** — for `git@github.com:myoning/myoning.git`.
- **Hetzner VPS** — for `root@<VPS_IP>` (deploys).

If you already use these keys on Mac, copy them across. If not, generate
fresh ones on Windows and add the public key to both GitHub (Settings →
SSH keys) and the VPS (`~/.ssh/authorized_keys` on the box).

```bash
ssh-keygen -t ed25519 -C "samuel-windows@myoning"
# Press enter through prompts (default path is fine).
# Public key lives at: ~/.ssh/id_ed25519.pub
```

Verify both:

```bash
ssh -T git@github.com           # should greet you by username
ssh root@<VPS_IP> 'hostname' # should print "ubuntu-8gb-ash-1"
```

## 4. Secrets file

Recreate `~/.myoning/secrets.env` with perms 600. Either copy from the
Mac (cleanest) or build fresh by pulling values from the VPS / your
password manager.

```bash
mkdir -p ~/.myoning
cat > ~/.myoning/secrets.env <<EOF
MYONING_DB_PASS=<copy from the VPS .env.prod or rotate>
CLOUDFLARE_API_TOKEN=<from Cloudflare dashboard if missing>
CLOUDFLARE_ZONE_ID=68c2290426a342a2a94da4008ea0b8aa
WHATSAPP_ACCESS_TOKEN=<the System User token; regenerate in Meta BM if lost>
WHATSAPP_PHONE_NUMBER_ID=<copy from the VPS .env.prod — do NOT trust old docs>
WHATSAPP_BUSINESS_ACCOUNT_ID=<copy from the VPS .env.prod>
OWNER_TEST_PHONE=+56912345678
EOF
chmod 600 ~/.myoning/secrets.env
```

The WhatsApp ids changed when production moved to the verified WABA — the
values on the VPS (`/opt/myoning-storefront-api/source/.env.prod`) are the
source of truth; never copy them from stale docs. App runtime secrets
(`DATABASE_URL`, `JWT_SECRET`, `SECRET_KEY_BASE`, WhatsApp) live only in the
VPS env files; this local file is for ad-hoc ops (Cloudflare purge, etc.).

## 5. Sanity checks

```bash
docker compose -f api/compose.yaml exec -T test mix test   # full suite green
ssh root@<VPS_IP> 'systemctl is-active myoning-storefront-api myoning-staging-api'
curl -s https://myoning.com/health
```

## 6. Deploys

```powershell
./bin/deploy-api.ps1 staging
./bin/deploy-api.ps1 prod
```

Fail-fast: runs the dockerized test suite first (skip only with
`-SkipTests`), ships source via tar-over-ssh, builds the release ON the VPS
(OTP parity), restarts the service, and smokes `/health`. It never touches
the remote `.env*` files. The Flutter-era scripts were retired to
`bin/legacy/` — **do not run them** (`deploy-web` would overwrite the prod
rollback artifact).

## 7. Editor extensions worth installing

- ElixirLS + Phoenix (HEEx) — the app code.
- GitLens.
- Dart + Flutter — only for the retired legacy tree.

## 8. The Cursor / Claude workflow

If you keep using Claude in Cursor on Windows: this repo's `CLAUDE.md`
and `STATE.md` are the canonical context — both auto-load. No further
setup. The global rules at `~/.claude/CLAUDE.md` apply if you sync that
file across Mac and Windows (recommended).
