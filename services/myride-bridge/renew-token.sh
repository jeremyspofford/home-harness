#!/usr/bin/env bash
# Keeps the bus bridge signed in to My Ride K-12 (daily cron).
# My Ride only allows website sign-in now, so this signs in with a headless
# browser using the login in 1Password (HH_OP_VAULT, item HH_MYRIDE_OP_ITEM,
# read with the service account token), and gives the bridge the new refresh
# token. It does that when the bridge says it's signed out, or when the last
# renewal is over 20 days old (tokens last about 30). --force renews now.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/../../scripts/lib.sh"
secrets="$HH_SECRETS"
stamp="$secrets/myride-token-renewed"
vault="${HH_OP_VAULT:?set HH_OP_VAULT}"
item="${HH_MYRIDE_OP_ITEM:?set HH_MYRIDE_OP_ITEM}"

status=$(curl -fsS http://127.0.0.1:8099/status) || { log "ERROR: bridge status page not answering"; exit 1; }
expired=$(printf '%s' "$status" | python3 -c 'import sys,json;print(json.load(sys.stdin).get("tokenExpired"))')
age_days=999
[ -f "$stamp" ] && age_days=$(( ($(date +%s) - $(stat -c %Y "$stamp")) / 86400 ))
if [ "${1:-}" != "--force" ] && [ "$expired" != "True" ] && [ "$age_days" -lt 20 ]; then
    log "ok: signed in, token renewed $age_days days ago"; exit 0
fi
log "renewing (signed out: $expired, last renewal: $age_days days ago)"

docker build -q -t myride-token-renewer "$here/token-renewer" >/dev/null
op() { docker run --rm -e OP_SERVICE_ACCOUNT_TOKEN="$(cat "$secrets/1password-service-account.token")" 1password/op:2 op "$@"; }
MYRIDE_EMAIL=$(op read "op://$vault/$item/username")
MYRIDE_PASSWORD=$(op read "op://$vault/$item/password")
export MYRIDE_EMAIL MYRIDE_PASSWORD
token=$(docker run --rm -e MYRIDE_EMAIL -e MYRIDE_PASSWORD myride-token-renewer) || { log "ERROR: website sign-in failed (see above)"; exit 1; }
unset MYRIDE_EMAIL MYRIDE_PASSWORD
[[ "$token" == eyJ* ]] || { log "ERROR: sign-in gave no token"; exit 1; }
printf '%s' "$token" | curl -fsS -X POST --data-binary @- http://127.0.0.1:8099/token >/dev/null
touch "$stamp"
log "renewed: bridge has a new token"
