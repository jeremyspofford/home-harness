# Secrets and layout

## Layout
- `~/home-infra/` - private git repo: `services/<name>/compose.yaml`, scripts, `RESTORE.md`. Never public: it names hosts and paths.
- `~/home-data/<name>/` - each app's data. Back this up, not the images.
- `~/.config/home-secrets/` - mode 700; every file in it mode 600. Compose files read it with `env_file:`.

## Getting a secret from the user
Write a small script per secret and have the user run it **in a real terminal** (SSH is fine; a `!` command in Claude Code cannot read input and exits silently):

```bash
#!/usr/bin/env bash
set -euo pipefail
f="$HOME/.config/home-secrets/NAME"
read -rsp "Paste the token: " v; echo
[[ -n "$v" ]] || { echo "Nothing pasted." >&2; exit 1; }
umask 077; printf '%s\n' "$v" > "$f"; chmod 600 "$f"
echo "Saved."
```
Then check the file exists and works (call the API with it) without printing it.

Generate machine-to-machine passwords yourself (`python3 -c 'import secrets;print(secrets.token_urlsafe(32))'`) straight into the file.

## Optional: 1Password vault for agents
- The user creates a vault per access group (e.g. "Agents - Home"), so a service account sees only that vault, never personal vaults.
- Service account: Developer -> Service Accounts. **Permissions cannot be changed after creation**; decide Read vs Read + Write first. Read + Write lets agents store secrets they generate; deleted items are recoverable for a while.
- Save its token with the script above as `1password-service-account.token`. Use the CLI in Docker: `docker run --rm -e OP_SERVICE_ACCOUNT_TOKEN="$(cat FILE)" 1password/op:2 op vault list`.
- Reference the vault by ID; names with en dashes vs hyphens trip up `op://` paths.
- Rate limit on family plans: about 1,000 reads per hour. Read at job start, not per request.
- Keep the files as the runtime copy and mirror them into the vault as Secure Notes (one per file, one hidden field per variable). Pipe the item JSON to `op item create -` so values never appear on a command line.
- Never store **only** in this vault the key that decrypts the backups: the service account token is inside those backups. That key belongs in the user's personal vault too.

## Verify
`stat -c '%a %n' ~/.config/home-secrets/*` shows 600 everywhere; the vault test reads one item and (if Write) creates and deletes a test note.
