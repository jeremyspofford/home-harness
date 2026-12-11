#!/usr/bin/env bash
# Saves one secret into the secrets folder without showing it. Run it in a
# real terminal (over SSH is fine): it needs a keyboard to read from.
#   save-secret.sh NAME            -> one value, file NAME
#   save-secret.sh NAME.env KEY    -> sets KEY=value inside NAME.env
set -euo pipefail
. "$(dirname "$0")/../lib.sh"
name=${1:?usage: save-secret.sh NAME [KEY]}; key=${2:-}
mkdir -p "$HH_SECRETS"; chmod 700 "$HH_SECRETS"; umask 077
read -rsp "Paste the value for ${key:-$name} (it won't show): " v; echo
[[ -n "$v" ]] || { echo "Nothing pasted; nothing saved." >&2; exit 1; }
f="$HH_SECRETS/$name"
if [[ -n "$key" ]]; then
    touch "$f"; grep -v "^$key=" "$f" > "$f.tmp" || true
    printf '%s=%s\n' "$key" "$v" >> "$f.tmp"; mv "$f.tmp" "$f"
else
    printf '%s\n' "$v" > "$f"
fi
chmod 600 "$f"; echo "Saved to $f"
