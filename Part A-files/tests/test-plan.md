# Test plan and results

Run from ops01 as vboxuser. Part A tests date 2026-12-02, automated tests (`t`) date 2026-12-15.
Evidence files are in `~/evidence/` on ops01 (`tests-YYYYMMDD-HHMM.txt`).

| ID | Test | Expected | Result |
|----|------|----------|--------|
| T01 | ping app01 by name from ops01 | replies | PASS |
| T02 | SSH key login ops01 -> app01 | works, no password | PASS |
| T03 | SSH password login | refused (publickey only) | PASS |
| T04 | SSH as root | refused | PASS |
| T05 | SSH as demouser | refused (AllowUsers) | PASS |
| T06a | UFW: 22 open, 5432 blocked | 22 open, 5432 blocked | PASS |
| T06b | /var/backups/shop is 750 root:shopadmins | yes | PASS |
| T06c | demouser cannot list /var/backups/shop | Permission denied | PASS |
| T07 | laptop key login, password refused | key works, password refused | PASS |
| T08 | /health returns status ok | ok | PASS |
| T09 | /products lists products | Demo items | PASS |
| T10 | POST /api/orders | 201 | PASS |
| T11 | GET /api/orders without token | 401 | PASS |
| T12 | /metrics exposed | shop_http_requests_total | PASS |
| T13 | PostgreSQL port 5432 from ops01 | not reachable | PASS |
| T14 | node_exporter :9100 from ops01 | reachable | PASS |
| T15-T18 | app container: read-only fs, cap_drop ALL, no-new-privileges, uid 10001 | all set | PASS |
| T19 | UFW active on app01 | active | PASS |
| T20 | Prometheus targets up | >= 4 up | PASS |
| T21 | Grafana health | ok | PASS |
| T22 | alert rules loaded | ShopAppDown present | PASS |
| T23 | backup run on app01 | success | PASS |
| T24 | backup checksum valid | OK | PASS |
| T25 | backup metrics file written | present | PASS |
| T26 | restore from the backup | success | PASS |
| T27 | data equals backup state after restore | order count equal | PASS |
| T28 | pull backups to ops01 | success | PASS |
| T29 | copy exists on ops01 | file listed | PASS |

| T30 | From the laptop: 8080 reachable, 9100 and 5432 not reachable | PASS (8080 True, 9100 False, 5432 False) |
| T31 | Docker/UFW bypass experiment: publish test port 18099 with no UFW rule | RESULT: reachable (HTTP 200) - Docker bypasses UFW; app port bound to host-only IP, db not published (see risks.md) |
| T32 | Alert test: stop shop-app | ShopAppDown firing after ~45 s; app healthy again ~10 s after start; alert resolved ~15 s later - PASS |
| T33 | S3 copy: upload, list, download, sha256 compare, SSE | PASS (also automatic check in `t`, 23 of 23 passed) |
| T34 | DR drill (see below) | PASS with notes |
| T35 | Reboot both VMs: static IPs, UFW, containers, monitoring come back | PASS (2026-12-17: all containers up, 4 targets UP, /health ok, clock correct; automatic suite 22/23, only the S3 check fails because the lab keys were removed) |
| T36 | Ansible idempotence: run site.yml twice | second run changed=0 on both hosts | PASS (2026-12-17: two runs, app01 changed=0, ops01 changed=0; earlier runs showed changed=1-2, fixed, see evidence/logs) |

## T34 disaster-recovery drill (2026-12-15)
Scenario: app01 is lost. It was powered off and reverted to the Part A snapshot (Ubuntu, network, users; no Docker, no app).
| Step | Time (UTC) |
|------|-----------|
| Server lost (power off + revert) | ~13:47 |
| Bootstrap by hand (root console / password) | until ~14:14 (first attempt lost time, see below) |
| Ansible rebuild started | 14:14:15 |
| Ansible rebuild finished (failed=0) | 14:20:01 (5 min 46 s) |
| Restore from ops01 copy + smoke test passed (5/5), orders=4, products=3 | 14:22:21 |

Result: the data in the newest backup (13:32 UTC) was restored; data loss is the changes after the last nightly backup (RPO 24 h).
Measured: first attempt about 35 min total because of the bootstrap problem; with the documented bootstrap the expected RTO is about 12-15 min (target 30 min).

Findings:
1. The snapshot kept the OLD password of vboxuser. After a revert, change passwords again.
2. Ubuntu 26.04 uses `sudo-rs`; Ansible `-K` (become password) times out with it. A fresh server needs the passwordless sudo drop-in
   (`/etc/sudoers.d/90-ansible`) created once by hand or via `su`; the `common` role then manages it.
3. AWS keys on app01 are gone after a rebuild and must be placed again; the restore itself used the ops01 copy and needed no AWS.
4. Time must be correct before the first run (apt refuses repositories "from the future"); `chrony` is installed by the `common` role.
