#!/usr/bin/env bash
# Nightly Scrypted backup (cron). Scrypted keeps running throughout.
#
#   1. Archive $HH_DATA/scrypted into $HH_BACKUPS/scrypted/.
#   2. Prove the archived database opens and still lists devices.
#   3. Copy the archive to the cloud through the encrypted rclone remote.
#   4. Keep the newest KEEP_LOCAL archives here and KEEP_REMOTE_DAYS days on Drive.
#
# Restore: stop the container, replace $HH_DATA/scrypted with the archive's
# "scrypted" folder (sudo tar -xzf FILE -C $HH_DATA), start it.
# Archives hold the camera password and HomeKit keys: keep them private.
set -euo pipefail
. "$(dirname "$0")/../lib.sh"

SRC="$HH_DATA/scrypted"
DEST="$HH_BACKUPS/scrypted"
REMOTE="$HH_RCLONE_CRYPT:Scrypted"
KEEP_LOCAL=$HH_KEEP_LOCAL
KEEP_REMOTE_DAYS=$HH_KEEP_REMOTE_DAYS
CONTAINER=scrypted

# Open the archived database inside the Scrypted container, which ships the
# LevelDB library. Works on a throwaway copy; the live database is not touched.
verify() {
    local archive=$1 tmp name rc=0
    if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER"; then
        log "verify skipped: container $CONTAINER is not running"
        return 0
    fi
    tmp=$(mktemp -d)
    name=/tmp/backup-verify-$$
    tar -xzf "$archive" -C "$tmp" scrypted/scrypted.db
    docker exec "$CONTAINER" rm -rf "$name"
    docker cp -q "$tmp/scrypted/scrypted.db" "$CONTAINER:$name"
    docker exec -w /server "$CONTAINER" node -e '
        const { ClassicLevel } = require("classic-level");
        (async () => {
            const db = new ClassicLevel(process.argv[1], { valueEncoding: "utf8" });
            await db.open();
            let devices = 0;
            for await (const [key] of db.iterator()) if (key.startsWith("PluginDevice/")) devices++;
            await db.close();
            if (!devices) throw new Error("no devices found in the copy");
            console.log("verified: " + devices + " devices");
        })().catch(e => { console.error("verify failed: " + e.message); process.exit(1); });
    ' "$name" || rc=$?
    docker exec "$CONTAINER" rm -rf "$name"
    rm -rf "$tmp"
    return "$rc"
}

umask 077
mkdir -p "$DEST"
file="$DEST/scrypted-$(date +%Y%m%d-%H%M%S).tar.gz"
log "backup start: $file"

# The copy is taken while Scrypted runs, so a write can land mid-copy. Retry
# until a copy verifies.
ok=0
for attempt in 1 2 3; do
    rc=0
    tar -czf "$file.partial" -C "$(dirname "$SRC")" "$(basename "$SRC")" || rc=$?
    # tar exits 1 when a file changed while it was read; verify decides if that matters.
    if [ "$rc" -le 1 ] && verify "$file.partial"; then
        ok=1
        break
    fi
    log "attempt $attempt failed (tar exit $rc), retrying"
    sleep 20
done
if [ "$ok" -ne 1 ]; then
    rm -f "$file.partial"
    log "ERROR: no verified backup was produced"
    exit 1
fi
mv "$file.partial" "$file"
log "local backup ok: $(du -h "$file" | cut -f1)"

# Keep the newest KEEP_LOCAL archives.
ls -1t "$DEST"/scrypted-*.tar.gz | tail -n +$((KEEP_LOCAL + 1)) | xargs -r rm --

# copy, not sync: a wiped local folder must never empty the Drive copy.
if rclone listremotes | grep -qx "$HH_RCLONE_REMOTE:" && rclone listremotes | grep -qx "$HH_RCLONE_CRYPT:"; then
    # The local archive is already safe; a failed upload must still be loud.
    if ! rclone copy "$file" "$REMOTE"; then
        log "ERROR: upload to the cloud failed; the local archive is intact"
        exit 1
    fi
    rclone delete --min-age "${KEEP_REMOTE_DAYS}d" "$REMOTE" \
        || log "WARNING: could not prune old archives on the cloud"
    log "uploaded to the cloud ($REMOTE)"
else
    log "the cloud is not configured yet: upload skipped"
fi
log "backup done"
