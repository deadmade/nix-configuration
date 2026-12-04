# Alertmanager heartbeat arrives every 10 minutes although repeat_interval is 5m

- **Seen:** 2026-12-04, deadMon's Watchdog and ClusterAlive routes (`hosts/deadMon/alerting.nix`): `group_wait 0s`,
  `repeat_interval 5m`, `group_interval` left at its 5m default. Measured with Alertmanager 0.35.1 at a 1:30 time
  scale: one beat per two group_interval ticks.
- **Cause:** repeat_interval is checked only on group_interval ticks. The notification log stamps the send a few
  milliseconds after the tick, so at the next tick slightly less than 5m has passed and the repeat waits one more tick.
  The upstream docs' "rounded up to the next multiple" understates it when the two are equal.
- **Fix:** `repeat_interval = "4m"` (any value below the group_interval), which fires on every 5m tick. Branch
  `fix/deadmon-ingest-secrets`, Task 3.
- **Spot it next time:** a route whose repeat_interval equals its (possibly inherited) group_interval beats at twice
  that period; keep repeat_interval below group_interval when the period matters (dead-man's-switch pings).
