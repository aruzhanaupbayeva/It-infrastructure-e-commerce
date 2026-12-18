#!/usr/bin/env bash
# TinyShop database backup (runs on app01, installed as /usr/local/sbin/shop-backup).
#
# What it does
#   1. pg_dump (custom format) from the db container -> /var/backups/shop/shop-<ts>.dump
#   2. checks the dump is readable (pg_restore --list) and writes a .sha256 file
#   3. deletes local backups older than RETENTION_DAYS
#   4. optional: copies the dump to S3 if S3_BUCKET is set and the aws CLI works (Student C)
#   5. writes Prometheus metrics for node_exporter's textfile collector,
#      so a missing/old backup raises an alert (BackupTooOld)
#
# Schedule: /etc/cron.d/shop-backup (daily, see Ansible role "backup").  RPO = 24 h.
# Off-host copy: ops01 pulls /var/backups/shop with rsync (role "backup_pull").
set -Eeuo pipefail
umask 027
# cron runs with PATH=/usr/bin:/bin; the AWS CLI lives in /snap/bin (snap) or /usr/local/bin (v2 installer)
export PATH="$PATH:/usr/local/sbin:/usr/local/bin:/snap/bin"

CONFIG=${SHOP_BACKUP_CONFIG:-/etc/shop/backup.env}
# shellcheck source=/dev/null
[[ -r "$CONFIG" ]] && source "$CONFIG"

COMPOSE_FILE=${COMPOSE_FILE:-/opt/shop/docker/compose.yaml}
BACKUP_DIR=${BACKUP_DIR:-/var/backups/shop}
BACKUP_GROUP=${BACKUP_GROUP:-shopadmins}
RETENTION_DAYS=${RETENTION_DAYS:-7}
TEXTFILE_DIR=${TEXTFILE_DIR:-/var/lib/node_exporter/textfile}
DB_SERVICE=${DB_SERVICE:-db}
DB_NAME=${DB_NAME:-shop}
DB_USER=${DB_USER:-shop}
S3_BUCKET=${S3_BUCKET:-}
S3_PREFIX=${S3_PREFIX:-app01}

ts=$(date +%Y%m%d-%H%M%S)
name="shop-$ts.dump"
file="$BACKUP_DIR/$name"
start=$(date +%s)

log() { echo "$(date -Is) shop-backup: $*"; logger -t shop-backup -- "$*" 2>/dev/null || true; }

write_metrics() {  # write_metrics <status 1|0> [size]
  [[ -d "$TEXTFILE_DIR" ]] || return 0
  local tmp="$TEXTFILE_DIR/.shop_backup.prom.$$" out="$TEXTFILE_DIR/shop_backup.prom"
  {
    echo "# HELP shop_backup_last_status 1 if the last backup run succeeded, 0 if it failed."
    echo "# TYPE shop_backup_last_status gauge"
    echo "shop_backup_last_status $1"
    echo "# HELP shop_backup_last_run_timestamp_seconds Time of the last backup run."
    echo "# TYPE shop_backup_last_run_timestamp_seconds gauge"
    echo "shop_backup_last_run_timestamp_seconds $(date +%s)"
    if [[ "$1" == 1 ]]; then
      echo "# HELP shop_backup_last_success_timestamp_seconds Time of the last successful backup."
      echo "# TYPE shop_backup_last_success_timestamp_seconds gauge"
      echo "shop_backup_last_success_timestamp_seconds $(date +%s)"
      echo "# HELP shop_backup_last_size_bytes Size of the last successful backup."
      echo "# TYPE shop_backup_last_size_bytes gauge"
      echo "shop_backup_last_size_bytes ${2:-0}"
      echo "# HELP shop_backup_last_duration_seconds Duration of the last successful backup."
      echo "# TYPE shop_backup_last_duration_seconds gauge"
      echo "shop_backup_last_duration_seconds $(( $(date +%s) - start ))"
    elif [[ -f "$out" ]]; then
      # keep the last success time so the "too old" alert still works after a failure
      grep -E '^shop_backup_last_(success_timestamp_seconds|size_bytes) ' "$out" || true
    fi
  } > "$tmp"
  chmod 644 "$tmp"
  mv -f "$tmp" "$out"   # atomic: node_exporter never reads a half-written file
}

on_error() {
  log "FAILED (line $1)"
  rm -f "$file.partial"
  write_metrics 0
}
trap 'on_error $LINENO' ERR

dc() { docker compose -f "$COMPOSE_FILE" "$@"; }

mkdir -p "$BACKUP_DIR"
log "starting backup of database '$DB_NAME' to $file"

dc exec -T "$DB_SERVICE" pg_dump -U "$DB_USER" -d "$DB_NAME" --format=custom > "$file.partial"

# A dump that pg_restore cannot list is useless - fail now, not on restore day.
dc exec -T "$DB_SERVICE" pg_restore --list < "$file.partial" > /dev/null

mv "$file.partial" "$file"
( cd "$BACKUP_DIR" && sha256sum "$name" > "$name.sha256" )
chgrp "$BACKUP_GROUP" "$file" "$file.sha256" 2>/dev/null || true
chmod 640 "$file" "$file.sha256"
size=$(stat -c %s "$file")
log "backup OK: $name ($size bytes)"

deleted=$(find "$BACKUP_DIR" -maxdepth 1 -name 'shop-*.dump*' -mtime +"$RETENTION_DAYS" -print -delete | wc -l)
log "retention: removed $deleted file(s) older than $RETENTION_DAYS days"

if [[ -n "$S3_BUCKET" ]]; then
  if command -v aws > /dev/null 2>&1 \
     && aws s3 cp --only-show-errors "$file" "s3://$S3_BUCKET/$S3_PREFIX/$name" \
     && aws s3 cp --only-show-errors "$file.sha256" "s3://$S3_BUCKET/$S3_PREFIX/$name.sha256"; then
    log "offsite copy OK: s3://$S3_BUCKET/$S3_PREFIX/$name"
  else
    # The local backup is still valid; ops01 also pulls a copy. Report, do not fail.
    log "WARNING: S3 upload failed or aws CLI missing - local + ops01 copies only"
  fi
fi

write_metrics 1 "$size"
log "done in $(( $(date +%s) - start ))s"
