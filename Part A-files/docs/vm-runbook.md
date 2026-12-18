# VM runbook

## Create (what was done)
1. New VM `serv01` (Ubuntu Server 26.04.1, 2 GB RAM, 2 CPU, 20 GB disk), user vboxuser.
2. Snapshot `clean-install` taken before any lab change.
3. Hostname set to app01, VM renamed app01, Adapter 2 (Host-only) added.
4. Full clone -> `ops01` (new MAC addresses). On the clone: new hostname, SSH host keys regenerated,
   machine-id regenerated (clones share these otherwise).
5. openssh-server installed on both (it was not installed in the base image).

## Operate
- Start/stop from VirtualBox Manager. Console login is local; SSH from laptop: `ssh vboxuser@192.168.56.104` / `.105`.
- Admin shell: `sudo -i`.

## Snapshots
| VM | Snapshot | State |
|----|----------|-------|
| app01 | clean-install | clean OS, before any lab change (DR drill reverts to this) |
| app01 | part-A-done | Part A finished (users, SSH hardening, UFW, static IP) |
| ops01 | part-A-done | Part A finished (ansible-core, git, keys, UFW, static IP). ops01 has no clean-install snapshot: it was cloned from app01 before any change, but the clone itself was only snapshotted after setup |

## Done on ops01 (A2.8)
- ansible-core 2.20.1 and git 2.53.0 installed. Separate deploy key (`id_ed25519_deploy`) added to the GitHub repo as a read-only deploy key; `ssh -T git@github.com` authenticates; repo cloned to `~/It-infrastructure-e-commerce` (was empty).
- Ansible key (`id_ed25519_ansible`) and GitHub deploy key are two different keys.

## Not done yet (honest status)
- Docker on app01 (Student B). No containers exist yet.
- Integration session IS1.
