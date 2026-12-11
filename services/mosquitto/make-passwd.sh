#!/usr/bin/env bash
# Builds Mosquitto's password file from $HH_SECRETS/mqtt.env. Creates random
# passwords the first time: one login for Home Assistant (MQTT_HA_USER) and
# one for the bus bridge (MQTT_USERNAME). Run before the first start, or after
# changing a password. Then add the MQTT integration in Home Assistant with
# 127.0.0.1:1883 and the MQTT_HA_* login.
set -euo pipefail
. "$(dirname "$0")/../../scripts/lib.sh"
f="$HH_SECRETS/mqtt.env"
if [[ ! -f "$f" ]]; then
    mkdir -p "$HH_SECRETS"; umask 077
    pw() { python3 -c 'import secrets;print(secrets.token_urlsafe(36))'; }
    printf 'MQTT_HA_USER=homeassistant\nMQTT_HA_PASSWORD=%s\nMQTT_USERNAME=bridge\nMQTT_PASSWORD=%s\n' "$(pw)" "$(pw)" > "$f"
    echo "Created $f with new passwords"
fi
# shellcheck disable=SC1090
. "$f"
base="$HH_DATA/mosquitto"
sudo mkdir -p "$base/auth" "$base/data"
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
docker run --rm -v "$tmp:/p" eclipse-mosquitto:2 sh -c \
  "mosquitto_passwd -b /p '$MQTT_HA_USER' '$MQTT_HA_PASSWORD' && mosquitto_passwd -b /p '$MQTT_USERNAME' '$MQTT_PASSWORD'" 2>/dev/null
sudo install -o 1883 -g 1883 -m 0600 "$tmp" "$base/auth/passwd"
sudo chown -R 1883:1883 "$base"
echo "Password file written to $base/auth/passwd"
