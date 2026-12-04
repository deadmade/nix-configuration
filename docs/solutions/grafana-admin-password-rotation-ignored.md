# Rotated Grafana admin password is ignored after restart; the old one still logs in

- **Seen:** 2026-12-04, deadMon: the sops secret `grafana-admin-password` restarts `grafana.service`, but after a
  rotation the new password got 401 and the old one 200 (reproduced with Grafana 13.3.2 and
  `admin_password = $__file{…}`).
- **Cause:** Grafana applies `security.admin_password` only when it creates the admin user in an empty database;
  later starts never touch it.
- **Fix:** an `ExecStartPre` on `grafana.service` (`hosts/deadMon/backend.nix`) that runs
  `grafana cli --homepath <pkg>/share/grafana --config <the server's config.ini> admin reset-admin-password --password-from-stdin`
  from the unit credential. No first-boot guard is needed: on an empty database the cli runs the migrations and
  creates the admin itself. Pass the server's own `config.ini`; with only a database-path override the cli loads
  Grafana's default `secret_key`. Branch `fix/deadmon-ingest-secrets`, Task 2 and review fix 3. Sessions opened
  before a rotation stay valid.
- **Spot it next time:** any `services.grafana.settings.security.admin_password` fed from a rotating secret needs
  this reset; check by booting, changing the credential, restarting, and logging in with the old password (must be 401).
