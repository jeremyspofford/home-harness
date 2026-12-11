#!/usr/bin/env bash
# Copies the files in the secrets folder (HH_SECRETS) into the 1Password vault
# HH_OP_VAULT, one Secure Note per file, titled "<hostname>: <file>".
# A .env file gets one hidden field per variable; any other file gets one
# hidden field "file" holding its whole content. Items that already exist are
# skipped unless --update is given. Values never appear on the command line.
#   push-to-1password.sh [--update] [file ...]
set -euo pipefail
. "$(dirname "$0")/../lib.sh"
dir="$HH_SECRETS"
vault="${HH_OP_VAULT:?set HH_OP_VAULT in harness.env}"
token=$(cat "$dir/1password-service-account.token")
update=0; [[ "${1:-}" == --update ]] && { update=1; shift; }

# Not copied: the service account token itself, the bus bridge's stamp file,
# and the backup recovery key (it must also live in your personal vault,
# because a restore needs it before this token is back).
skip=" 1password-service-account.token myride-token-renewed backup-recovery-key.txt "

op() { docker run --rm -i -e OP_SERVICE_ACCOUNT_TOKEN="$token" 1password/op:2 op "$@"; }

files=("$@"); [[ ${#files[@]} -gt 0 ]] || mapfile -t files < <(cd "$dir" && ls)
existing=$(op item list --vault "$vault" --format json | python3 -I -c 'import sys,json; print("\n".join(i["title"] for i in json.load(sys.stdin)))')

for f in "${files[@]}"; do
    [[ "$skip" == *" $f "* ]] && continue
    title="$(hostname): $f"
    json=$(python3 -I - "$dir/$f" "$title" <<'PY'
import sys, json, os
path, title = sys.argv[1], sys.argv[2]
text = open(path).read()
fields = []
if path.endswith(".env"):
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        k, v = line.split("=", 1)
        fields.append({"label": k, "type": "CONCEALED", "value": v.strip().strip('"').strip("'")})
else:
    fields.append({"label": "file", "type": "CONCEALED", "value": text.rstrip("\n")})
fields.append({"id": "notesPlain", "type": "STRING", "purpose": "NOTES", "label": "notesPlain",
               "value": f"Copy of {path}. Written by push-to-1password.sh."})
print(json.dumps({"title": title, "category": "SECURE_NOTE", "fields": fields}))
PY
)
    if grep -qxF "$title" <<<"$existing"; then
        if [[ $update == 1 ]]; then
            op item delete "$title" --vault "$vault" >/dev/null
        else
            echo "exists, skipped: $title"; continue
        fi
    fi
    printf '%s' "$json" | op item create --vault "$vault" --format json - >/dev/null
    echo "saved: $title"
done
