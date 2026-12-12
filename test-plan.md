# Test plan (Part A)

Run from ops01 as vboxuser. Date: 2026-12-02.

| ID | Test | Expected | Result |
|----|------|----------|--------|
| T01 | ping app01 by name from ops01 | replies | PASS |
| T02 | SSH key login ops01 -> app01 | works, no password | PASS |
| T03 | SSH password login | refused (publickey only) | PASS |
| T04 | SSH as root | refused | PASS |
| T05 | SSH as demouser | refused (AllowUsers) | PASS |
| T06a | UFW: port 22 open, port 5432 blocked (from ops01) | 22 open, 5432 blocked | PASS |
| T06b | /var/backups/shop is 750 root:shopadmins; vboxuser is in shopadmins | yes | PASS |
| T06c | demouser cannot list /var/backups/shop | Permission denied | PASS (checked on app01) |
| T07 | laptop key login, password refused from laptop | STILL_IN / Permission denied (publickey) | PASS |

## Open items
- Docker-published port bypass of UFW: test after Docker is installed (needs Student B).
- Re-run T01–T06 after reboot of both VMs (IPs are static now; the ping check after the change passed: PING_BOTH_OK on both VMs).
