# Security plan

| Area | Measure | Where |
|------|---------|-------|
| Access | SSH keys only on app01, no root login, `AllowUsers vboxuser`, MaxAuthTries 3 | `roles/hardening` |
| Firewall | UFW default deny; only needed ports, restricted to the lab network or ops01 | `group_vars/*.yml`, `docs/network-plan.md` |
| Containers | non-root uid 10001, read-only filesystem, `cap_drop: ALL`, `no-new-privileges`, healthchecks, pinned image versions | `docker/compose.yaml` |
| Database | not published, only on the internal `backend` network | `docker/compose.yaml` |
| Secrets | Ansible Vault; `.env` is root-only (0600) on app01; nothing secret in Git (`.gitignore`) | `roles/shop_app` |
| App | admin endpoint needs a token (constant-time compare); input validated; only e-mail stored | `app/app.py` |
| Backups | root:shopadmins 0750 directory, checksums, off-host copy, optional encrypted S3 copy | `roles/backup*` |
| Cloud | S3 private (Block Public Access), SSE-S3, versioning, lifecycle, least-privilege policy, tags | `terraform/` |
| Monitoring | node/app/backup alerts | `monitoring/` |

Secret rules: no passwords, private keys, AWS keys or tokens in the repository, chat, documents or screenshots.
AWS Learner Lab temporary keys are placed by hand in `/root/.aws/credentials` (0600) and removed after use.
