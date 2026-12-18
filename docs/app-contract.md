# Application contract

| Item | Value |
|------|-------|
| Image | built from `docker/Dockerfile` (python:3.12.5-slim), user uid 10001 |
| Port | 8080 (bound to the host-only IP of app01 only) |
| Database | PostgreSQL 16.4, service `db`, network `backend` (internal, not published) |
| Volume | `shop_pgdata` (database files) |

| Endpoint | Method | Auth | Notes |
|----------|--------|------|-------|
| `/` | GET | none | HTML page |
| `/health` | GET | none | `{"database":"up","status":"ok"}`; used by healthchecks and Prometheus |
| `/products` | GET | none | product list |
| `/api/orders` | POST | none | body: email, product_id, quantity. Only the e-mail is stored (no names, no cards) |
| `/api/orders` | GET | `X-Admin-Token` | 401 without or with a wrong token |
| `/metrics` | GET | none (host-only network) | `shop_http_requests_total`, `shop_http_request_duration_seconds`, `shop_orders_created_total` |

Secrets (`DB_PASSWORD`, `ADMIN_TOKEN`) come from Ansible Vault and end up in a root-only `.env` on app01.
