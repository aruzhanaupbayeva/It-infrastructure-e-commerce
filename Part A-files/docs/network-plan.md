# Network plan (Part A)

Platform: VirtualBox on a Windows x64 laptop, Ubuntu Server 26.04.1 LTS (x86_64).
(The original assignment text assumes UTM/ARM64 and Ubuntu 24.04; this lab uses the real values below.)

| VM | Hostname | Host-only IP (enp0s8) | NAT IP (enp0s3) | RAM / CPU | Role |
|----|----------|-----------------------|-----------------|-----------|------|
| app01 | app01 | 192.168.56.104/24 | 10.0.2.15/24 | 2 GB / 2 | Docker host (shop-app, shop-db, node_exporter) |
| ops01 | ops01 | 192.168.56.105/24 | 10.0.2.15/24 | 2 GB / 2 | Ansible control node, Prometheus, Grafana |

- Adapter 1 = NAT (internet, apt). Adapter 2 = Host-only (VM-to-VM and laptop access).
- Name resolution: static entries in /etc/hosts on both VMs (app01, ops01).
- Host-only addresses are now **static** (netplan file `/etc/netplan/60-hostonly.yaml`, same addresses that DHCP had given).
  Note: they are inside the VirtualBox DHCP pool, so a third VM could in theory get the same address by DHCP.
- Clone caveat fixed on ops01: `/etc/netplan/00-installer-config.yaml` had the MAC of the original VM
  (netplan warning "Cannot find unique matching interface for enp0s3"); the MAC match was removed.
- The laptop (Windows host) is 192.168.56.1 on the host-only network.

## Ports (UFW, default deny incoming)

| VM | Port | Allowed from | Purpose |
|----|------|--------------|---------|
| app01 | 22/tcp | 192.168.56.0/24 | SSH |
| app01 | 8080/tcp | 192.168.56.0/24 | shop-app |
| app01 | 9100/tcp | 192.168.56.105 (ops01) | node_exporter |
| ops01 | 22/tcp | 192.168.56.0/24 | SSH |
| ops01 | 9090/tcp | 192.168.56.0/24 | Prometheus |
| ops01 | 3000/tcp | 192.168.56.0/24 | Grafana |

Known limitation: ports published by Docker bypass UFW (Docker edits iptables directly).
shop-db (PostgreSQL) must NOT be published. To be tested after Docker is installed (B).

## DNS approach
No DNS server is needed in a two-VM lab. The VMs resolve each other by static entries in `/etc/hosts`
(`app01 192.168.56.104`, `ops01 192.168.56.105`). Internet names (apt, Docker Hub, AWS) are resolved by the
VirtualBox NAT resolver (10.0.2.3). In production we would use a private DNS zone (for example Route 53 private
hosted zone) and a public name for the shop with TLS.

## Public / private addressing and routing
All addresses are private RFC 1918 (192.168.56.0/24 host-only, 10.0.2.0/24 NAT). There are no public IPs.
Default route goes through the NAT adapter; VM-to-VM and laptop traffic stays on the host-only network.
Connectivity tests: T01 (ping), T02/T07 (SSH), T13/T14/T30 (ports), `curl` to `/health`.

See `docs/network-diagram.png`.
