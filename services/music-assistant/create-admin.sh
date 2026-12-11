#!/usr/bin/env bash
# Create Music Assistant's first account with a random password, saved as
# MA_USERNAME and MA_PASSWORD in $HH_SECRETS/music-assistant.env.
# The server only accepts this for 15 minutes after its first start; if you
# missed it: harness down music-assistant && harness up music-assistant.
set -euo pipefail
. "$(dirname "$(readlink -f "$0")")/../../scripts/lib.sh"
f="$HH_SECRETS/music-assistant.env"
if [[ ! -s "$f" ]]; then
    (umask 077; printf 'MA_USERNAME=%s\nMA_PASSWORD=%s\n' "${1:-admin}" "$(python3 -c 'import secrets;print(secrets.token_urlsafe(18))')" > "$f")
fi
for _ in $(seq 1 60); do curl -fs -o /dev/null http://127.0.0.1:8095/info && break; sleep 2; done
python3 - "$f" <<'PY'
import json, sys, urllib.error, urllib.request
env = dict(l.strip().split("=", 1) for l in open(sys.argv[1]) if "=" in l)
body = json.dumps({"username": env["MA_USERNAME"], "password": env["MA_PASSWORD"]}).encode()
req = urllib.request.Request("http://127.0.0.1:8095/setup", body, {"Content-Type": "application/json"})
try:
    ok = json.load(urllib.request.urlopen(req, timeout=30)).get("success")
    print("account created:" if ok else "failed:", env["MA_USERNAME"])
    sys.exit(0 if ok else 1)
except urllib.error.HTTPError as e:
    sys.exit(f"not created ({e.code}): {e.read().decode()[:200]}")
PY
