#!/usr/bin/env bash
# Sends an alert through Home Assistant: a notification in its sidebar and a
# push to the phone set as HH_NOTIFY_SERVICE. Used when a job fails.
#   notify.sh "Title" "Message"
set -uo pipefail
. "$(dirname "$0")/lib.sh"
title=${1:-"Home Harness alert"}
message=${2:-"Something failed on $(hostname)."}
token=$(tr -d ' \r\n' < "$HH_SECRETS/home-assistant-token") || exit 1
body=$(python3 -I -c 'import json,sys; print(json.dumps({"title":sys.argv[1],"message":sys.argv[2]}))' "$title" "$message")
post() {
    curl -s -m 20 -o /dev/null -w '%{http_code}' -X POST \
        -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
        -d "$body" "http://127.0.0.1:8123/api/services/$1"
}
rc=0
[ "$(post persistent_notification/create)" = 200 ] || rc=1
[ -z "${HH_NOTIFY_SERVICE:-}" ] || [ "$(post "notify/$HH_NOTIFY_SERVICE")" = 200 ] || rc=1
exit "$rc"
