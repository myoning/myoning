# RETIRED — do not run

These scripts belong to the **Flutter-web era**, which ended when myoning.com
and staging.myoning.com were cut over to Phoenix LiveView (2026-05-26).

- `deploy-web` — DANGEROUS: `rsync --delete` into `/var/www/myoning-app`,
  which is now the frozen **prod rollback artifact**. Running it would
  overwrite the rollback with a stale Flutter build and purge Cloudflare.
- `deploy-staging.ps1` — deploys Flutter to `/var/www/myoning-staging-app`,
  which staging no longer serves (it proxies Phoenix on :4101). Note the
  VPS directory itself still holds `uploads/` served by nginx — the script
  is dead, the directory is not.
- `deploy-api` — predates LiveView: no `mix assets.deploy`, and its rsync
  would push stale local `priv/static/assets` over the server's digested
  bundle (silently broken CSS/JS).

Use **`bin/deploy-api.ps1 staging|prod`** instead. Delete this folder once
the rollback window closes (after removing the Flutter tree).
