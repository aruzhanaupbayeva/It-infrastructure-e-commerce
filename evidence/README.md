# Evidence index
Synthetic data only. No passwords, keys or tokens are stored here.

| Evidence | Where |
|----------|-------|
| Test table T01-T35 with expected/actual results | `tests/test-plan.md` |
| Automatic test runs (22/22, 23/23, 22/23) | `evidence/logs/tests-2026-12-17.txt` |
| Alert test (ShopAppDown) and Docker/UFW experiment | `tests/test-plan.md` (T31, T32); raw files on ops01 `~/evidence/alert-ufw-*.txt` |
| Ansible idempotence (two runs, changed=0) | `evidence/logs/ansible-idempotence-2026-12-17.txt` |
| Terraform init / validate / apply and the limitation | `evidence/logs/terraform-s3.txt`, `terraform/README.md` |
| Screenshots (Prometheus targets, Grafana dashboard, S3 settings) | to be added by the team: `evidence/screenshots/` |
