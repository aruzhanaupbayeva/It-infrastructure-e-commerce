#!/usr/bin/env bash
# Runs on ops01 (user vboxuser): pulls backups from app01 so a copy exists on another host.
# ops01 connects to app01, never the other way round (app01 holds no key to ops01).
set -Eeuo pipefail
SRC_HOST=${SRC_HOST:-app01}
SRC_DIR=${SRC_DIR:-/var/backups/shop/}
DEST=${DEST:-/opt/backups/app01/}
KEY=${KEY:-$HOME/.ssh/id_ed25519_ansible}
KEEP_DAYS=${KEEP_DAYS:-14}
rsync -a --chmod=D750,F640 \
  -e "ssh -i $KEY -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=accept-new" \
  --include='shop-*.dump' --include='shop-*.dump.sha256' --exclude='*' \
  "vboxuser@$SRC_HOST:$SRC_DIR" "$DEST"
find "$DEST" -maxdepth 1 -name 'shop-*.dump*' -mtime +"$KEEP_DAYS" -delete
logger -t shop-pull-backups "pulled backups from $SRC_HOST into $DEST"
