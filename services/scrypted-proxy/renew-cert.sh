#!/usr/bin/env bash
# Gets a fresh Tailscale certificate for HH_TS_HOSTNAME and restarts the
# proxy (Caddy reads certificate files only at start). Monthly cron; safe to
# run by hand. DRY_RUN=1 only runs the checks.
set -euo pipefail
. "$(dirname "$0")/../../scripts/lib.sh"
host="${HH_TS_HOSTNAME:?set HH_TS_HOSTNAME in harness.env (tailscale status --self)}"
dir="$HH_DATA/scrypted-proxy/certs"
mkdir -p "$dir"
command -v tailscale >/dev/null || { log "ERROR: tailscale not found"; exit 1; }
if [[ "${DRY_RUN:-0}" == 1 ]]; then
    log "dry run ok; current cert: $(openssl x509 -in "$dir/cert.crt" -noout -enddate 2>/dev/null || echo none)"; exit 0
fi
tailscale cert --cert-file "$dir/cert.crt" --key-file "$dir/cert.key" "$host"
chmod 600 "$dir/cert.key"
log "cert: $(openssl x509 -in "$dir/cert.crt" -noout -enddate)"
"$HH_ROOT/harness" up scrypted-proxy >/dev/null
docker restart scrypted-proxy >/dev/null
sleep 5
state=$(docker inspect -f '{{.State.Status}}' scrypted-proxy)
[[ "$state" == running ]] || { log "ERROR: proxy $state: $(docker logs --tail 20 scrypted-proxy 2>&1)"; exit 1; }
log "renewed; proxy running"
