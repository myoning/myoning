# Continuing myoning on Windows

The deploy scripts (`bin/deploy-web`, `bin/deploy-api`) are bash + assume
Unix paths (`~/.myoning/secrets.env`, `~/.cloudflare-token`, etc.). On
Windows the cleanest path is **Git Bash** or **WSL2**. Either gives you a
real bash, real `~`, real ssh — no rewriting of scripts needed.

This doc is the minimum to be productive again on a fresh Windows box.

## 1. One-time installs

- **Git for Windows** — comes with Git Bash. <https://git-scm.com/download/win>
- **Flutter SDK** (stable, 3.41+). <https://docs.flutter.dev/get-started/install/windows>
  Add to PATH so `flutter` works in Git Bash.
- **VS Code or Cursor** (editor of choice).
- **OpenSSH** (already built into Windows 10/11).

Optional but recommended:

- **GitHub CLI** (`gh`) for repo ops.
- **WSL2 + Ubuntu** if you prefer a full Linux env over Git Bash.

## 2. Clone the repo

```bash
# Make sure SSH is set up for github first — see section 3.
git clone git@github.com:myoning/myoning.git
cd myoning
flutter pub get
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
MYONING_DB_PASS=<from Mac or rotated>
CLOUDFLARE_API_TOKEN=<from Cloudflare dashboard if missing>
CLOUDFLARE_ZONE_ID=68c2290426a342a2a94da4008ea0b8aa
WHATSAPP_ACCESS_TOKEN=<the System User token, get from Mac or regenerate>
WHATSAPP_PHONE_NUMBER_ID=1066078013263329
WHATSAPP_BUSINESS_ACCOUNT_ID=959346923617189
OWNER_TEST_PHONE=+56912345678
EOF
chmod 600 ~/.myoning/secrets.env
```

The deploy scripts source this file via `source ~/.myoning/secrets.env`.
Git Bash respects that path.

## 5. Sanity checks

```bash
flutter doctor                  # green-ish (Android/iOS toolchains optional)
flutter analyze                 # should be clean
flutter test                    # 6 tests pass
flutter run -d chrome           # the buyer flow + admin should boot
```

## 6. Deploys (same as Mac)

```bash
./bin/deploy-web    # build + rsync + Cloudflare purge
./bin/deploy-api    # rsync src + remote release + restart + smoke /health
```

Both scripts fail-fast (`set -euo pipefail`). If one step breaks, the
deploy stops and tells you which.

## 7. Editor extensions worth installing

- Dart + Flutter (official).
- ElixirLS (for `api/` Phoenix code).
- GitLens.
- EditorConfig (project ships an implicit Dart formatter style).

## 8. The Cursor / Claude workflow

If you keep using Claude in Cursor on Windows: this repo's `CLAUDE.md`
and `STATE.md` are the canonical context — both auto-load. No further
setup. The global rules at `~/.claude/CLAUDE.md` apply if you sync that
file across Mac and Windows (recommended).
