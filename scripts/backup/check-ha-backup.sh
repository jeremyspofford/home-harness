#!/usr/bin/env bash
# 05:00 daily check: did last night's Home Assistant backup land?
# Added Dec 18, 2026 after the Dec 17, 2026 backup silently never landed.
set -uo pipefail
. "$(dirname "$0")/../lib.sh"

# MQTT status publishing for the Hearth dashboard (retained, best effort).
MQTT_USER=$(grep '^MQTT_USERNAME=' "$HH_SECRETS/mqtt.env" 2>/dev/null | cut -d= -f2- || true)
MQTT_PASS=$(grep '^MQTT_PASSWORD=' "$HH_SECRETS/mqtt.env" 2>/dev/null | cut -d= -f2- || true)
mqtt_status() {
    [ -n "$MQTT_USER" ] || return 0
    docker exec mosquitto mosquitto_pub -h localhost -p 1883 \
        -u "$MQTT_USER" -P "$MQTT_PASS" -r -t hearth/backup/status -m "$1" 2>/dev/null || true
}
today=$(date +%Y%m%d)
if ls "$HH_BACKUPS/homeassistant/homeassistant-$today-"*.tar.gz >/dev/null 2>&1; then
    log "check-ha-backup: ok, backup for $today exists"
    mqtt_status ok
    exit 0
fi
log "check-ha-backup: MISSING backup for $today"
mqtt_status missing
"$(dirname "$0")/../notify.sh" "Home Assistant backup missing" "No Home Assistant backup landed last night ($today). Check ~/home-backups/logs/homeassistant.log on the mini-pc."
exit 1
