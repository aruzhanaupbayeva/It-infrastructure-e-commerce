#!/usr/bin/env bash
# TinyShop database restore (installed as /usr/local/sbin/shop-restore on app01).
# Usage: sudo shop-restore /var/backups/shop/shop-YYYYmmdd-HHMMSS.dump
# 1. verifies the sha256 checksum next to the dump
# 2. restores into the running "db" container (replaces existing objects)
# 3. prints row counts so you can see the data is back
set -Eeuo pipefail
CONFIG=${SHOP_BACKUP_CONFIG:-/etc/shop/backup.env}
# shellcheck source=/dev/null
[[ -r "$CONFIG" ]] && source "$CONFIG"
COMPOSE_FILE=${COMPOSE_FILE:-/opt/shop/docker/compose.yaml}
DB_SERVICE=${DB_SERVICE:-db}
DB_NAME=${DB_NAME:-shop}
DB_USER=${DB_USER:-shop}

dump=${1:?usage: shop-restore <dump file>}
[[ -r "$dump" ]] || { echo "cannot read $dump" >&2; exit 1; }
dc() { docker compose -f "$COMPOSE_FILE" "$@"; }

if [[ -r "$dump.sha256" ]]; then
  ( cd "$(dirname "$dump")" && sha256sum -c "$(basename "$dump").sha256" ) || { echo "CHECKSUM MISMATCH - aborting" >&2; exit 2; }
else
  echo "WARNING: no .sha256 file next to the dump, skipping checksum" >&2
fi

echo "restoring $dump into database $DB_NAME ..."
dc exec -T "$DB_SERVICE" pg_restore -U "$DB_USER" -d "$DB_NAME" --clean --if-exists --no-owner < "$dump"
echo "restore finished. Row counts:"
dc exec -T "$DB_SERVICE" psql -U "$DB_USER" -d "$DB_NAME" -At -c \
  "SELECT 'products', count(*) FROM products UNION ALL SELECT 'orders', count(*) FROM orders;"
