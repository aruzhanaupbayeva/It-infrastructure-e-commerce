# Deployment and operations

## Deploy
Run from ops01 (Ansible control node):

    cd ~/tinyshop/ansible
    ansible-playbook playbooks/site.yml --vault-password-file ~/.vault_pass

Roles: `common`, `hardening`, `docker`, `node_exporter`, `shop_app`, `backup` (app01);
`monitoring`, `backup_pull` (ops01). The playbook is idempotent: a second run changes almost nothing.
The Ansible user has passwordless sudo (`/etc/sudoers.d/90-ansible`) - a lab trade-off, see `risks.md`.

## Backup (RPO 24 h)
- 02:00 every night on app01: `/usr/local/sbin/shop-backup` (pg_dump custom format, sha256 file,
  local retention 7 days, writes Prometheus metrics via the node_exporter textfile collector).
- 03:00 every night on ops01: `/usr/local/bin/shop-pull-backups` copies the dumps to `/opt/backups/app01` (retention 14 days).
- Optional third copy to S3 when `backup_s3_bucket` is set and keys are placed by hand (see `aws-design.md`).
- Alerts: `BackupFailed`, `BackupTooOld` (> 25 h).

## Restore (RTO 30 min)
    sudo /usr/local/sbin/shop-restore /var/backups/shop/shop-YYYYmmdd-HHMMSS.dump
It verifies the checksum, restores into the running database and prints row counts.

## Disaster recovery runbook (tested 2026-12-15, see tests/test-plan.md T34)
1. New or reverted app01 with the Part A baseline (network 192.168.56.104, user vboxuser, ops01 key in authorized_keys).
2. Bootstrap once from the app01 console as root: set the clock (`date`), create `/etc/sudoers.d/90-ansible`
   (`vboxuser ALL=(ALL) NOPASSWD:ALL`, mode 440). Ansible `-K` does not work with sudo-rs on Ubuntu 26.04.
3. On ops01: `ansible-playbook playbooks/site.yml --vault-password-file ~/.vault_pass` (about 6 minutes).
4. Copy the newest dump and its `.sha256` from `/opt/backups/app01` (or S3) to `/var/backups/shop` on app01 and run
   `sudo /usr/local/sbin/shop-restore <dump>`.
5. `scripts/smoke-test.sh 192.168.56.104`; compare row counts. Change passwords if a snapshot restored old ones.

## Monitoring
Prometheus http://192.168.56.105:9090 (targets, alerts), Grafana http://192.168.56.105:3000
(dashboard "TinyShop overview"). Alerts: ShopAppDown, NodeDown, DiskUsageHigh, HighErrorRate, BackupFailed, BackupTooOld.
