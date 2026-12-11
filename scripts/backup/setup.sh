#!/usr/bin/env bash
# Nightly backup of the harness setup itself, so the machine can be rebuilt:
#   - this repo, including your harness.env
#   - the crontab and the list of containers
#   - rclone's config and the secrets folder (HH_SECRETS)
#   - the Matter Server's pairing data, if it runs (losing it means re-pairing
#     every Matter device)
# Archives hold tokens: they stay private here and are encrypted in the cloud.
set -euo pipefail
. "$(dirname "$0")/../lib.sh"

DEST="$HH_BACKUPS/setup"
REMOTE="$HH_RCLONE_CRYPT:Setup"
KEEP_LOCAL=30
KEEP_REMOTE_DAYS=90

umask 077
mkdir -p "$DEST"
file="$DEST/setup-$(date +%Y%m%d-%H%M%S).tar.gz"
log "backup start: $file"
stage=$(mktemp -d)
trap 'rm -rf "$stage" "$file.partial"' EXIT

crontab -l > "$stage/crontab.txt" 2>/dev/null || true
docker ps -a --format '{{.Names}}\t{{.Image}}\t{{.Status}}' > "$stage/containers.txt"
extra=(crontab.txt containers.txt)
if docker ps --format '{{.Names}}' | grep -qx matter-server; then
    docker exec matter-server tar -czf - -C /data . > "$stage/matter-server-data.tar.gz"
    gzip -t "$stage/matter-server-data.tar.gz"
    extra+=(matter-server-data.tar.gz)
fi
rclone_conf=$(rclone config file | tail -1)

# -h: harness.env may be a symlink to a private config repo; store its content.
tar -h -czf "$file.partial" \
    -C "$(dirname "$HH_ROOT")" "$(basename "$HH_ROOT")" \
    -C "$(dirname "$HH_SECRETS")" "$(basename "$HH_SECRETS")" \
    -C "$(dirname "$rclone_conf")" "$(basename "$rclone_conf")" \
    -C "$stage" "${extra[@]}"

gzip -t "$file.partial"
tar -tzf "$file.partial" > "$stage/members.txt"
for member in "$(basename "$HH_ROOT")/harness.env" "$(basename "$rclone_conf")" crontab.txt; do
    grep -qxF "$member" "$stage/members.txt" || { log "ERROR: $member missing"; exit 1; }
done
mv "$file.partial" "$file"
log "local backup ok: $(du -h "$file" | cut -f1)"
ls -1t "$DEST"/setup-*.tar.gz | tail -n +$((KEEP_LOCAL + 1)) | xargs -r rm --

if ! rclone copy "$file" "$REMOTE"; then
    log "ERROR: upload failed; the local archive is intact"
    exit 1
fi
rclone delete --min-age "${KEEP_REMOTE_DAYS}d" "$REMOTE" || log "WARNING: could not prune old archives in the cloud"
log "uploaded ($REMOTE)"
log "backup done"
