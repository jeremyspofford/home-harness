#!/usr/bin/env bash
# Manual fallback: gives the bus bridge a My Ride sign-in token by hand.
# Sign in at https://myridek12.tylerapp.com on a computer, open the browser
# console (F12, Console), paste the snippet from http://127.0.0.1:8099/snippet
# and press Enter: the token is copied. Then run this and paste it (hidden).
set -euo pipefail
read -rsp "Paste the My Ride token: " token; echo
[[ "$token" == eyJ* ]] || { echo "That doesn't look like a token (it should start with eyJ)." >&2; exit 1; }
printf '%s' "$token" | curl -fsS -X POST --data-binary @- http://127.0.0.1:8099/token >/dev/null
sleep 5
curl -fsS http://127.0.0.1:8099/status | python3 -c 'import sys,json;d=json.load(sys.stdin);print("Signed in" if not d.get("tokenExpired") else "Not signed in yet: "+str(d.get("login")))'
