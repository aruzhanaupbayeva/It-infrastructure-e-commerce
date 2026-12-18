# Architecture (Team 01, TinyShop e-commerce)

## 1. Business requirements and assumptions
Scenario: small online shop with a product catalogue and orders. Priorities: protect customer and order
data, keep the application available, be able to recover it.

- Data is synthetic. An order stores only a demo e-mail, product id and quantity (data minimization).
  There are no passwords or payment data. Customer accounts are out of scope: the scenario needs
  infrastructure quality, not application features.
- Lab size: one laptop, two VMs, one AWS Academy account for the off-site backup.
- Assumption: the lab network is trusted only for the laptop and the two VMs (host-only network).

## 2. Diagrams
- `docs/infrastructure-diagram.png` - components and data paths.
- `docs/network-diagram.png` - addresses, ports, trust boundary.

## 3. Components and why we chose them
| Area | Choice | Alternatives considered | Why |
|------|--------|-------------------------|-----|
| Compute | 2 local Ubuntu 26.04 VMs (VirtualBox) | all in AWS EC2; one VM | Free, snapshots for DR drills, two clearly separated roles (app / operations) |
| App runtime | Docker Compose, Flask + gunicorn, PostgreSQL 16 | bare install, Kubernetes | Reproducible, small; Kubernetes is too heavy for 2 GB VMs |
| Automation | Ansible (8 roles) + Ansible Vault | shell scripts, Puppet | Agentless over SSH, idempotent, readable |
| Cloud | AWS S3 bucket for off-site backups | EC2 for the whole shop | Academy limits; S3 is cheap and fits the backup use case (hybrid design) |
| IaC | Terraform (S3 bucket) | AWS CLI only | Declarative; the CLI script is the tested fallback because of a Learner Lab policy |
| Monitoring | Prometheus + Grafana + node_exporter | Zabbix, CloudWatch | Standard, light, works offline |
| Backup | nightly pg_dump + sha256, pull copy on ops01, optional S3 copy | volume snapshots only | Logical dumps are portable and restorable by one script |

## 4. Normal request flow
1. A user (the laptop browser) opens `http://192.168.56.104:8080/products`.
2. UFW on app01 allows 8080 from the lab network only.
3. Docker maps the port (bound to the host-only IP) to `shop-app` (gunicorn, uid 10001).
4. `shop-app` queries `shop-db` on the internal Docker network `backend` (not published).
5. The answer returns the same way; the request is counted in `/metrics`.
6. Prometheus on ops01 scrapes `/metrics` and node_exporter every 15 s; Grafana shows them.

## 5. Trust boundaries
| Boundary | Control |
|----------|---------|
| Internet <-> lab | NAT, outbound only, no port forwarding |
| Laptop <-> app01 | UFW: only 22 and 8080 |
| ops01 <-> app01 | SSH key (Ansible, backup pull); node_exporter 9100 only from ops01 |
| app container <-> host | non-root, read-only fs, cap_drop ALL, no-new-privileges |
| app <-> database | internal Docker network, DB not published |
| lab <-> AWS | temporary keys placed by hand, private bucket, least-privilege policy |

## 6. Limitations
Single host for the app (no high availability), HTTP without TLS in the lab, Docker-published ports bypass UFW
(tested, see `docs/risks.md`), passwordless sudo for the Ansible user (lab trade-off), Learner Lab keys are temporary.
