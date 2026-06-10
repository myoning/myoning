# nginx site configs (reference copies)

Snapshots of the VPS configs (`root@<VPS_IP>:/etc/nginx/sites-available/`)
so the repo records how traffic reaches the app. **The live truth is on the
VPS** — if you change a site there, re-download it here in the same commit.

- `myoning-web.conf` — the apex vhost: `myoning.com` proxies Phoenix on
  `:4100` (LiveView cutover 2026-05-26, `/uploads/` alias added 2026-06-10),
  `www` → 301 apex, plus the legacy `games.myoning.com` blocks.
- `staging.myoning.com.conf` — staging: proxies Phoenix on `:4101`,
  `/uploads/` alias to the persistent staging dir.

Pattern for both: nginx terminates TLS (Certbot), proxies everything to
loopback Phoenix with websocket upgrade headers, and serves `/uploads/`
straight from a persistent directory that deploys never touch.
