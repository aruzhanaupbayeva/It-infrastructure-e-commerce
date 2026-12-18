# Risks and limitations (honest list)

| # | Risk / limitation | Impact | Mitigation / status |
|---|-------------------|--------|---------------------|
| 1 | Ports published by Docker bypass UFW | a published port is reachable even if UFW denies it | the app port is bound to the host-only IP; the database is not published; node_exporter uses host networking so UFW filters 9100. Experiment documented in `tests/test-plan.md` |
| 2 | `vboxuser` has passwordless sudo for Ansible | a stolen key of vboxuser means root | key has no passphrase only on ops01 (lab); in production use a passphrase/agent or a restricted sudoers file |
| 3 | ops01 still allows SSH password login | brute force from the lab network | lab-only network; UFW limits the source; harden later |
| 4 | Single host, single database | no high availability | RPO 24 h / RTO 30 min accepted for a small shop |
| 5 | VM clock was 10 days behind (apt failed) | package installs fail | fixed by hand; `chrony` is installed by the `common` role |
| 9 | Ansible `-K` fails with sudo-rs (Ubuntu 26.04) | cannot bootstrap a rebuilt server with a sudo password | one-time bootstrap of `/etc/sudoers.d/90-ansible`, documented in the DR runbook |
| 10 | Snapshots keep old passwords and lose AWS keys | revert restores stale credentials | change passwords and re-place keys after a revert |
| 6 | AWS Learner Lab keys are temporary | the S3 copy stops when the lab session ends | local + ops01 copies stay the primary copies; S3 is the extra third copy |
| 7 | Learner Lab may block IAM/other services | IaC or policies may fail | AccessDenied is documented, never bypassed (`aws-design.md`) |
| 8 | Default VM password was shared in chat once | credential exposure | passwords changed on both VMs; treat the old one as compromised |
