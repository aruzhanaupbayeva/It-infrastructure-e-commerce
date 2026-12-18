# Backup and disaster recovery

| Item | Value |
|------|-------|
| Scope | PostgreSQL database `shop` (products, orders). Configuration is in Git/Ansible, so it is rebuilt, not backed up |
| Method | `pg_dump` custom format + sha256 file, script `/usr/local/sbin/shop-backup` (role `backup`) |
| Frequency | daily 02:00 on app01; pull to ops01 at 03:00 |
| Retention | 7 days on app01, 14 days on ops01, S3 lifecycle 30 days |
| Locations | 1) app01 `/var/backups/shop` (750 root:shopadmins); 2) ops01 `/opt/backups/app01`; 3) S3 `tinyshop-team01-backups-5207` (optional third copy) |
| RPO | 24 hours (one backup per day) |
| RTO | 30 minutes target |
| Restore | `/usr/local/sbin/shop-restore <file>` (checks sha256, recreates the database) |
| Detection | alerts BackupFailed and BackupTooOld (> 25 h); Grafana panels "Last backup OK" and "Backup age" |

## Tests and evidence (see `tests/test-plan.md`)
- T23-T29: backup, checksum, restore, order count equal, pull to ops01.
- T33: S3 upload/download, sha256 equal, SSE-S3.
- T34 disaster drill: app01 lost and reverted at about 13:47 UTC; rebuild by Ansible 14:14:15-14:20:01
  (5 min 46 s, failed=0); restore of `shop-20261215-133238.dump` and smoke test 5/5 at 14:22:21.

## Lessons learned
- The first attempt took about 35 minutes: Ansible `-K` does not work with `sudo-rs` (Ubuntu 26.04) and a reverted
  snapshot restored an old password. Now the `common` role creates a sudoers drop-in and the runbook has a bootstrap step;
  expected RTO 12-15 minutes.
- A snapshot revert also removes temporary AWS keys and brings back old passwords: rotate after every revert.
- The system clock must be correct before apt (chrony added to the `common` role).
- Keep at least one backup copy outside the host (ops01) and one outside the lab (S3).
