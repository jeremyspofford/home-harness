#!/usr/bin/env bash
# Writes the secrets folder (HH_SECRETS) from the 1Password vault HH_OP_VAULT:
# every Secure Note titled "<hostname>: <file>" becomes that file. 1Password is
# the main copy; the files are the local cache the services read, so the house
# still starts when 1Password can't be reached. Values are never printed.
#   pull-from-1password.sh [file ...]     (default: every matching note)
set -euo pipefail
. "$(dirname "$0")/../lib.sh"
vault="${HH_OP_VAULT:?set HH_OP_VAULT in harness.env}"
tokfile="$HH_SECRETS/1password-service-account.token"
[[ -s "$tokfile" ]] || { echo "No service account token yet: harness secret 1password-service-account.token" >&2; exit 1; }
mkdir -p "$HH_SECRETS"; chmod 700 "$HH_SECRETS"
prefix="$(hostname): "
OP_SERVICE_ACCOUNT_TOKEN="$(cat "$tokfile")" docker run --rm -i -e OP_SERVICE_ACCOUNT_TOKEN 1password/op:2 sh -c '
    op item list --vault "$1" --categories "Secure Note" --format json | op item get - --reveal --format json' _ "$vault" \
| python3 -I "$(dirname "$0")/write_secret_files.py" "$HH_SECRETS" "$prefix" "$@"
