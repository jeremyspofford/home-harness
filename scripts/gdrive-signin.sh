#!/usr/bin/env bash
# Signs rclone in to Google Drive for the encrypted backups, with your own
# Google OAuth client ("Web application" type, redirect URI
# http://127.0.0.1:53682/), because rclone's shared client is rate limited.
#
# Run it from your own computer so its browser can reach rclone here:
#   ssh -t -L 53682:127.0.0.1:53682 <you>@<this machine> <app>/harness gdrive-signin
#
# Argument: the client JSON downloaded from Google Cloud
# (default: $HH_SECRETS/google-oauth-client.json).
#
# The first time, it also creates the encrypted remote (HH_RCLONE_CRYPT) in
# HH_RCLONE_FOLDER with new random passwords, saved to
# $HH_SECRETS/backup-recovery-key.txt. Copy that file's contents into your
# personal password manager: nothing else can decrypt the backups.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
JSON=${1:-$HH_SECRETS/google-oauth-client.json}
[[ -r "$JSON" ]] || { echo "Client file not found: $JSON (download it from Google Cloud > Credentials)" >&2; exit 1; }
chmod 600 "$JSON"

creds=$(python3 -I - "$JSON" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
kind = next(iter(data))
if kind not in ("installed", "web"):
    sys.exit(f'unexpected client file type "{kind}"')
print(data[kind]["client_id"]); print(data[kind]["client_secret"])
PY
)
client_id=$(sed -n 1p <<<"$creds"); client_secret=$(sed -n 2p <<<"$creds")

if ss -tln | grep -q ':53682 '; then
    echo "Port 53682 is in use: another sign-in is still running." >&2; exit 1
fi

conf=$(rclone config file | tail -1)
mkdir -p "$(dirname "$conf")"; touch "$conf"
cp -p "$conf" "$conf.before-signin"
restore() { cp -p "$conf.before-signin" "$conf"; echo "Sign-in did not finish: previous settings restored." >&2; }
trap restore ERR
rclone listremotes | grep -qx "$HH_RCLONE_REMOTE:" && rclone config delete "$HH_RCLONE_REMOTE"

echo "Open the link below in the browser on the computer you ran ssh from, and allow access."
echo "Leave this window open until it says Done."
# stdout would print the saved token, so it is dropped; the link arrives on stderr.
rclone config create "$HH_RCLONE_REMOTE" drive scope=drive.file \
    client_id="$client_id" client_secret="$client_secret" >/dev/null
trap - ERR

if ! rclone listremotes | grep -qx "$HH_RCLONE_CRYPT:"; then
    umask 077
    p1=$(python3 -c 'import secrets;print(secrets.token_urlsafe(32))')
    p2=$(python3 -c 'import secrets;print(secrets.token_urlsafe(32))')
    printf 'rclone crypt remote %s (%s:%s)\npassword=%s\npassword2=%s\n' \
        "$HH_RCLONE_CRYPT" "$HH_RCLONE_REMOTE" "$HH_RCLONE_FOLDER" "$p1" "$p2" > "$HH_SECRETS/backup-recovery-key.txt"
    rclone config create "$HH_RCLONE_CRYPT" crypt remote="$HH_RCLONE_REMOTE:$HH_RCLONE_FOLDER" \
        filename_encryption=off password="$p1" password2="$p2" --obscure >/dev/null
    echo
    echo "Created the encrypted remote. Its passwords are in $HH_SECRETS/backup-recovery-key.txt:"
    echo "copy them into your personal password manager now. Without them the backups can't be opened."
fi

echo; echo "Testing an upload..."
t=$(mktemp); echo "home harness test $(date)" > "$t"
rclone copyto "$t" "$HH_RCLONE_CRYPT:signin-test.txt" && rclone deletefile "$HH_RCLONE_CRYPT:signin-test.txt"
rm -f "$t"
echo "Done. Nightly backups will upload from now on."
