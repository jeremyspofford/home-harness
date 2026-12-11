#!/usr/bin/env bash
# Nightly whole-machine backup with restic, encrypted, to HH_RESTIC_REPO.
# Covers HH_SYSTEM_BACKUP_PATHS (default: your home folder and /etc) minus
# caches and reinstallable tools (system.exclude), plus lists of installed
# packages. HH_SYSTEM_BACKUP_PRE/POST run around the file reading, e.g. to
# pause a game server's saving; POST always runs.
#
# restic runs as /usr/local/sbin/restic-backup, a copy allowed to read every
# file, so root-owned container data is included without running rclone as
# root. `harness install-restic` creates it (again after a restic upgrade).
#
# Keeps 7 daily, 4 weekly and 12 monthly snapshots. On Sundays it also prunes
# and verifies 2% of the stored data.
set -euo pipefail
. "$(dirname "$0")/../lib.sh"

RESTIC=/usr/local/sbin/restic-backup
[[ -x "$RESTIC" ]] || { log "ERROR: $RESTIC missing; run: harness install-restic"; exit 1; }
export RESTIC_REPOSITORY="$HH_RESTIC_REPO"
export RESTIC_PASSWORD_FILE="$HH_SECRETS/restic-password"
STATE="$HOME/.local/state/home-harness"
paths=(); for p in $HH_SYSTEM_BACKUP_PATHS; do [[ "$p" == "~"* ]] && p="$HOME${p:1}"; paths+=("$p"); done

post() { [[ -z "${HH_SYSTEM_BACKUP_POST:-}" ]] || bash -c "$HH_SYSTEM_BACKUP_POST" || true; }
trap post EXIT

mkdir -p "$STATE"
log "backup start"
dpkg --get-selections > "$STATE/packages.txt" 2>/dev/null || true
apt-mark showmanual > "$STATE/packages-manual.txt" 2>/dev/null || true
flatpak list --app --columns=application > "$STATE/flatpaks.txt" 2>/dev/null || true
crontab -l > "$STATE/crontab.txt" 2>/dev/null || true

[[ -z "${HH_SYSTEM_BACKUP_PRE:-}" ]] || bash -c "$HH_SYSTEM_BACKUP_PRE"
excl="$HH_ROOT/scripts/backup/system.exclude"
[[ -f "$HH_ROOT/system.exclude.local" ]] && extra=(--exclude-file "$HH_ROOT/system.exclude.local") || extra=()
"$RESTIC" backup --one-file-system --exclude-caches --exclude-file "$excl" "${extra[@]}" \
    --tag nightly "${paths[@]}"
post; trap - EXIT

"$RESTIC" forget --tag nightly --keep-daily 7 --keep-weekly 4 --keep-monthly 12
if [[ $(date +%u) == 7 ]]; then
    "$RESTIC" prune
    "$RESTIC" check --read-data-subset=2%
fi
log "backup done"
