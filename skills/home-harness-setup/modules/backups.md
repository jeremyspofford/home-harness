# Backups

Three layers; offer each. All jobs: cron, log to a file, and on failure push to the phone through HA (`notify_ha.sh "Title" "Message"`, which posts `persistent_notification.create` and the phone's `notify.mobile_app_*`).

## 1. Per-app nightly archives (encrypted, to the cloud)
- **rclone** with a **crypt** remote on top of the cloud remote (e.g. `gdrive-crypt:` over `gdrive:`). For Google Drive, create one Google Cloud **Web OAuth client** and reuse it for everything; the user signs in once in a browser (`rclone authorize` on their own computer if the server has no screen).
- The crypt passwords are the **backup recovery key**. The user must save them in their **personal** password manager; nothing else can decrypt the archives.
- **Home Assistant** (Docker): archive `/config` from inside the container, but snapshot the history DB with SQLite's backup API first (copying the live `home-assistant_v2.db` can give a corrupt copy):
  ```bash
  docker exec homeassistant python3 -c "import sqlite3;s=sqlite3.connect('/config/home-assistant_v2.db');d=sqlite3.connect('/tmp/ha-db-snapshot/home-assistant_v2.db');s.backup(d)"
  ```
  then tar `/config` (excluding the live db files) plus the snapshot, `gzip -t` it, check key files are inside, `rclone copy` to the crypt remote, keep N locally and N days remotely. On HA OS use HA's built-in backups with a cloud target instead.
- **Scrypted**: tar `~/home-data/scrypted` (stop not needed; check the archive opens).
- **Setup**: the infra repo, scripts, crontab, rclone config, the secrets folder, Matter server data.
- Stagger the jobs a few minutes apart overnight.

## 2. Whole-machine backup (restic)
- `apt install restic`. Repository on the cloud through rclone: `RESTIC_REPOSITORY=rclone:gdrive:<host>-restic` (restic encrypts itself; use the plain remote). Password in the secrets folder, generated, and also in the vault.
- To read root-owned container data without running rclone as root, use a private capability copy:
  ```bash
  sudo install -o root -g "$USER" -m 0750 /usr/bin/restic /usr/local/sbin/restic-backup
  sudo setcap cap_dac_read_search=+ep /usr/local/sbin/restic-backup
  ```
  (redo after restic upgrades).
- Back up `$HOME` and `/etc`, `--one-file-system --exclude-caches`, with an exclude file for caches and reinstallable tools (`~/.cache`, `~/.npm`, language toolchains, flatpak, model downloads). Save package lists (`dpkg --get-selections`, `apt-mark showmanual`, `flatpak list`) and the crontab first.
- Pause apps that write constantly while they're read (e.g. game servers: `save hold` ... `save resume`), with a `trap` that always resumes.
- `forget --keep-daily 7 --keep-weekly 4 --keep-monthly 12` nightly; `prune` and `check --read-data-subset=2%` weekly.
- Run `backup --dry-run` first to show the user the size.

## 3. Restore guide
Write `RESTORE.md` in the infra repo: what's needed (recovery key, cloud account), how to download and decrypt, how to restore each app, the whole-machine restic commands, and a checklist to confirm it works. Update it whenever a module is added.

## Verify
Run each job once by hand; its log says uploaded; `rclone ls` / `restic snapshots` shows it; restore one file to a temp folder and compare.
