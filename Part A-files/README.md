# TinyShop - IT Infrastructure Final Project (Team 1)

A small e-commerce service (catalog, orders) run on two Ubuntu VMs with Docker,
automated with Ansible, monitored with Prometheus and Grafana, with nightly backups
and an off-site copy in AWS S3 (Terraform).

| Part | Owner | Folder |
|------|-------|--------|
| A - VMs, network, users, SSH, firewall, DR drill | Student A | `docs/`, `ansible/roles/common`, `hardening` |
| B - Docker app, Ansible, monitoring, backup scripts | Student B | `app/`, `docker/`, `monitoring/`, `ansible/`, `scripts/` |
| C - AWS S3, Terraform, Ansible Vault, security docs | Student C | `terraform/`, `ansible/.../vault.yml.example`, `docs/security-plan.md`, `docs/aws-design.md` |

## Architecture

    laptop (192.168.56.1) --8080--> app01 (192.168.56.104)
                                     |- shop-app (Flask+gunicorn, non-root, read-only fs)
                                     |- shop-db  (PostgreSQL 16, internal network only)
                                     '- node_exporter (:9100, only ops01 may connect)
    ops01 (192.168.56.105)  Ansible control node, Prometheus :9090, Grafana :3000
       |-- scrapes app01 (:8080/metrics, :9100) and itself
       |-- pulls backups from app01 every night (rsync over SSH) -> /opt/backups/app01
    app01 --(optional, keys given by hand)--> AWS S3 bucket (private, encrypted, versioned)

Diagrams: `docs/infrastructure-diagram.png`, `docs/network-diagram.png`. Evidence index: `evidence/README.md`.

Details: `docs/architecture.md`, `docs/backup-disaster-recovery.md`, `docs/network-plan.md`, `docs/deployment-and-operations.md`, `docs/security-plan.md`,
`docs/aws-design.md`, `docs/risks.md`, `tests/test-plan.md`.

## Quick start (on ops01)

    cd ansible
    cp inventory/group_vars/all/vault.yml.example inventory/group_vars/all/vault.yml
    # put real random secrets in it (openssl rand -hex 20), then:
    ansible-vault encrypt inventory/group_vars/all/vault.yml
    ansible-playbook playbooks/site.yml --ask-vault-pass --ask-become-pass
    ../scripts/smoke-test.sh 192.168.56.104

## Rules
No passwords, private keys, AWS keys, `.env`, Vault password or Terraform state in Git.
All data is synthetic. Secrets are shared only by private message.

## Acknowledgements and AI use
The Flask demo application, Ansible roles, scripts, documents and report were prepared with the help of an AI
assistant (Claude by Anthropic) and tested by the team on its own VMs. Public tools used: Ubuntu, Docker, PostgreSQL,
Ansible, Prometheus, Grafana, node_exporter, Terraform and AWS S3 documentation. Every student must be able to explain
the files of the whole project. Repository name for submission: `it-infrastructure-final-team-01`.
