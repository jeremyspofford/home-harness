# Shared by the harness CLI and every script: loads harness.env, expands ~ in
# paths, and exports the settings so Docker Compose can fill in the templates.
# shellcheck shell=bash
HH_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HH_CONFIG="${HH_CONFIG:-$HH_ROOT/harness.env}"
if [[ ! -f "$HH_CONFIG" ]]; then
    echo "No $HH_CONFIG yet. Run 'harness init' and fill it in." >&2
    return 1 2>/dev/null || exit 1
fi
set -a
# shellcheck disable=SC1090
. "$HH_CONFIG"
set +a
for v in HH_DATA HH_SECRETS HH_BACKUPS HH_LOGS; do
    val="${!v:-}"; [[ "$val" == "~"* ]] && val="$HOME${val:1}"
    export "$v=$val"
done
export HH_ROOT HH_CONFIG
export PATH="$HOME/.local/bin:$PATH"

log() { printf '%s %s\n' "$(date '+%F %T')" "$*"; }
module_on() { [[ " $HH_MODULES " == *" $1 "* ]]; }
secret() { cat "$HH_SECRETS/$1"; }
