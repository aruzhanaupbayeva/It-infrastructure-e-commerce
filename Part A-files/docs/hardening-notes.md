# Hardening notes (app01)

## Users and groups
- `vboxuser` (admin, sudo) is in group `shopadmins`.
- `demouser` is a normal user for the permission demo (no SSH access, not in shopadmins).
- Group `shopadmins` (gid 1001).

## Directories
| Path | Owner:Group | Mode | Why |
|------|-------------|------|-----|
| /opt/shop | root:shopadmins | 2775 | app files, group-writable, new files inherit group |
| /var/backups/shop | root:shopadmins | 750 | backups readable only by admins |
| /opt/monitoring (ops01) | root:shopadmins | 2775 | monitoring config |

## SSH (drop-in /etc/ssh/sshd_config.d/01-hardening.conf)
PasswordAuthentication no, KbdInteractiveAuthentication no, PermitRootLogin no,
PubkeyAuthentication yes, MaxAuthTries 3, LoginGraceTime 30, X11Forwarding no, AllowUsers vboxuser.
Drop-in name starts with 01 so it wins (first match wins in sshd).
Applied only after key login was verified from ops01 and from the laptop. Original root session kept open.
Rollback: `rm /etc/ssh/sshd_config.d/01-hardening.conf && systemctl reload ssh`.

## Keys
- ops01 -> app01: ed25519 key `~/.ssh/id_ed25519_ansible` on ops01 (user vboxuser).
  Lab choice: no passphrase so Ansible can run unattended. Private key never leaves ops01 and is never committed.
- Laptop -> app01: laptop's own ed25519 public key in authorized_keys.

## Firewall
UFW enabled, default deny incoming / allow outgoing, rules listed in network-plan.md.
SSH rule was added before enabling UFW.
