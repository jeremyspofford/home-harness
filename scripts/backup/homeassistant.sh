#!/usr/bin/env bash
# Nightly Home Assistant backup (cron). Home Assistant keeps running throughout.
#
#   1. Take a consistent snapshot of the history database (SQLite backup API;
#      copying the live file while it is written can corrupt the copy).
#   2. Archive /config plus that snapshot, from inside the container, because
#      some settings files are readable by root only.
#   3. Prove the archive is readable and holds the key settings files.
#   4. Copy it to the cloud through the encrypted rclone remote.
#   5. Keep the newest KEEP_LOCAL archives here and KEEP_REMOTE_DAYS days on Drive.
#
# Restore (C = $HH_DATA/homeassistant, F = the archive):
#   docker stop homeassistant
#   sudo mv C C.old && sudo mkdir C
#   sudo tar -xzf F -C C --strip-components=1 config
#   sudo tar -xzf F -C C --strip-components=2 tmp/ha-db-snapshot
#   docker start homeassistant
# Archives hold logins and integration tokens: keep them private.
set -euo pipefail
. "$(dirname "$0")/../lib.sh"

# MQTT status publishing: the Hearth dashboard reads these retained topics
# through discovery sensors. Best effort only; a publish problem must never
# fail a backup, so every call is guarded.
MQTT_ENV="$HH_SECRETS/mqtt.env"
MQTT_USER=$(grep '^MQTT_USERNAME=' "$MQTT_ENV" 2>/dev/null | cut -d= -f2- || true)
MQTT_PASS=$(grep '^MQTT_PASSWORD=' "$MQTT_ENV" 2>/dev/null | cut -d= -f2- || true)
mqtt_pub() {
    [ -n "$MQTT_USER" ] || return 0
    docker exec mosquitto mosquitto_pub -h localhost -p 1883 \
        -u "$MQTT_USER" -P "$MQTT_PASS" -r -t "$1" -m "$2" 2>/dev/null \
        || log "WARNING: could not publish $1 to MQTT"
}
mqtt_discovery() {
    mqtt_pub homeassistant/sensor/hearth_backup_last/config '{"name":"Hearth last backup","unique_id":"hearth_backup_last_success","object_id":"hearth_last_backup","state_topic":"hearth/backup/last_success","device":{"identifiers":["hearth_backup"],"name":"Hearth backup"}}'
    mqtt_pub homeassistant/sensor/hearth_backup_size/config '{"name":"Hearth last backup size","unique_id":"hearth_backup_size_mb","object_id":"hearth_last_backup_size","state_topic":"hearth/backup/size_mb","unit_of_measurement":"MB","state_class":"measurement","device":{"identifiers":["hearth_backup"],"name":"Hearth backup"}}'
    mqtt_pub homeassistant/sensor/hearth_backup_status/config '{"name":"Hearth backup status","unique_id":"hearth_backup_status","object_id":"hearth_backup_status","state_topic":"hearth/backup/status","device":{"identifiers":["hearth_backup"],"name":"Hearth backup"}}'
    mqtt_pub homeassistant/sensor/hearth_backup_location/config '{"name":"Hearth backup location","unique_id":"hearth_backup_location","object_id":"hearth_backup_location","state_topic":"hearth/backup/location","device":{"identifiers":["hearth_backup"],"name":"Hearth backup"}}'
}

DEST="$HH_BACKUPS/homeassistant"
REMOTE="$HH_RCLONE_CRYPT:Home Assistant"
KEEP_LOCAL=$HH_KEEP_LOCAL
KEEP_REMOTE_DAYS=$HH_KEEP_REMOTE_DAYS
CONTAINER=homeassistant
DB=home-assistant_v2.db
SNAP=/tmp/ha-db-snapshot   # inside the container

umask 077
mkdir -p "$DEST"
file="$DEST/homeassistant-$(date +%Y%m%d-%H%M%S).tar.gz"
log "backup start: $file"

if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
    log "ERROR: container $CONTAINER is not running; no backup was made"
    mqtt_pub hearth/backup/status failed
    exit 1
fi

cleanup() {
    local rc=$?
    docker exec "$CONTAINER" rm -rf "$SNAP" 2>/dev/null || true
    rm -f "$file.partial"
    if [ "$rc" -ne 0 ]; then mqtt_pub hearth/backup/status failed || true; fi
}
trap cleanup EXIT

# 1. Database snapshot. Skipped if the history database is not SQLite.
docker exec "$CONTAINER" sh -c "rm -rf $SNAP && mkdir -p $SNAP"
have_db=0
if docker exec "$CONTAINER" test -f "/config/$DB"; then
    docker exec "$CONTAINER" python3 -c '
import sqlite3, sys
src = sqlite3.connect("file:" + sys.argv[1] + "?mode=ro", uri=True, timeout=120)
dst = sqlite3.connect(sys.argv[2])
src.backup(dst)
src.close()
result = dst.execute("PRAGMA quick_check").fetchone()[0]
rows = dst.execute("SELECT count(*) FROM states").fetchone()[0]
dst.execute("PRAGMA journal_mode=DELETE")
dst.close()
if result != "ok":
    sys.exit("database snapshot failed its check: " + result)
print("database snapshot ok: %d state rows" % rows)
' "/config/$DB" "$SNAP/$DB"
    have_db=1
else
    log "no $DB in /config: history database not included"
fi

# 2. Archive. Left out: the live database (the snapshot replaces it), logs,
# caches, and Home Assistant's own backups folder.
docker exec "$CONTAINER" tar -czf - -C / \
    --exclude="config/$DB" --exclude="config/$DB-wal" --exclude="config/$DB-shm" \
    --exclude='config/home-assistant.log*' --exclude='config/.ha_run.lock' \
    --exclude='config/backups' --exclude='config/tts' --exclude='config/.cache' \
    config "${SNAP#/}" > "$file.partial"

# 3. Verify.
gzip -t "$file.partial"
listing=$(tar -tzf "$file.partial")
need="config/configuration.yaml config/.storage/core.config_entries config/.storage/auth"
[ "$have_db" -eq 1 ] && need="$need ${SNAP#/}/$DB"
for member in $need; do
    if ! grep -qxF "$member" <<<"$listing"; then
        log "ERROR: $member is missing from the archive"
        exit 1
    fi
done
if grep -qE "^config/$DB" <<<"$listing"; then
    log "ERROR: the live database leaked into the archive"
    exit 1
fi
entries=$(tar -xzOf "$file.partial" config/.storage/core.config_entries \
    | python3 -I -c 'import json, sys; print(len(json.load(sys.stdin)["data"]["entries"]))')
log "verified: $(wc -l <<<"$listing") files, $entries integrations"

mv "$file.partial" "$file"
log "local backup ok: $(du -h "$file" | cut -f1)"

# Tell the Hearth dashboard about this backup (retained MQTT, discovery first).
mqtt_discovery
mqtt_pub hearth/backup/last_success "$(date -d "@$(stat -c%Y "$file")" '+%F %T')"
mqtt_pub hearth/backup/size_mb "$(awk -v b="$(stat -c%s "$file")" 'BEGIN { printf "%.1f", b / 1048576 }')"
mqtt_pub hearth/backup/location "Beelink ~/home-backups/homeassistant, plus Google Drive (encrypted)"
mqtt_pub hearth/backup/status ok

# 4. Keep the newest KEEP_LOCAL archives.
ls -1t "$DEST"/homeassistant-*.tar.gz | tail -n +$((KEEP_LOCAL + 1)) | xargs -r rm --

# 5. copy, not sync: a wiped local folder must never empty the Drive copy.
if rclone listremotes | grep -qx "$HH_RCLONE_REMOTE:" && rclone listremotes | grep -qx "$HH_RCLONE_CRYPT:"; then
    if ! rclone copy "$file" "$REMOTE"; then
        log "ERROR: upload to the cloud failed; the local archive is intact"
        exit 1
    fi
    rclone delete --min-age "${KEEP_REMOTE_DAYS}d" "$REMOTE" \
        || log "WARNING: could not prune old archives on the cloud"
    log "uploaded to the cloud ($REMOTE)"
else
    log "the cloud is not configured: upload skipped"
fi
log "backup done"
