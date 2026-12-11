# Rebuilding a Home Harness machine

What to do if the machine dies. Your settings and secrets come back from the
**setup** backup, so the rest is mostly `harness up`.

## What you need

- **The backup recovery key**: the two rclone crypt passwords (`password` and `password2`) you saved in your personal password manager. Without them the backups can't be decrypted.
- Access to the cloud account the backups went to.
- A Linux machine with Docker, Python 3 and (if you used it) Tailscale, signed in to the same Tailscale account.

## 1. Get the backups

1. Install rclone. Download the newest archive from each folder (`Setup`, `Home Assistant`, `Scrypted`) into `~/restore`.
2. Decrypt them with a crypt remote over that folder:
   ```sh
   rclone config create local-crypt crypt remote=$HOME/restore filename_encryption=off password='PASSWORD' password2='SALT' --obscure
   rclone copy local-crypt: ~/restore/decrypted
   ```

## 2. Settings, secrets and this app

If your secrets are in 1Password (HH_OP_VAULT): clone this repo, restore your `harness.env`, save the service account token with `./harness secret 1password-service-account.token`, and run `./harness secrets pull`. Otherwise use the setup archive:

```sh
tar -xzf ~/restore/decrypted/setup-*.tar.gz -C ~/restore/setup
```
It holds the app folder with your `harness.env`, the secrets folder, `rclone.conf`, `crontab.txt` and (if used) `matter-server-data.tar.gz`. Put each back where `harness.env` says (`HH_SECRETS`, the app folder), and `rclone.conf` in `~/.config/rclone/`. Then:

```sh
cd <app folder> && ./harness init && ./harness check
```

## 3. Home Assistant

```sh
C=$HH_DATA/homeassistant; F=~/restore/decrypted/homeassistant-*.tar.gz
sudo mkdir -p $C
sudo tar -xzf $F -C $C --strip-components=1 config
sudo tar -xzf $F -C $C --strip-components=2 tmp/ha-db-snapshot
./harness up homeassistant
```

## 4. Scrypted

```sh
sudo tar -xzf ~/restore/decrypted/scrypted-*.tar.gz -C $HH_DATA
./harness up scrypted
```

Then set Scrypted's server address (Settings > Scrypted Server Address) to the new machine's home-network IP and reload the HomeKit plugin. The cameras keep their Apple Home pairings.

## 5. Matter

```sh
sudo mkdir -p $HH_DATA/matter-server && sudo tar -xzf ~/restore/setup/matter-server-data.tar.gz -C $HH_DATA/matter-server
./harness up matter-server
```

## 6. Everything else

```sh
./harness up                      # every part in HH_MODULES
services/mosquitto/make-passwd.sh # if mosquitto is on (before its first start)
sudo mkdir -p $HH_DATA/myride-bridge && sudo chown 100:101 $HH_DATA/myride-bridge   # bus bridge, if on
services/myride-bridge/renew-token.sh --force
./harness install-restic && ./harness cron --install
```

Anything else from the old machine (game worlds, documents) is in the whole-machine backup:

```sh
export RESTIC_REPOSITORY=<HH_RESTIC_REPO> RESTIC_PASSWORD_FILE=$HH_SECRETS/restic-password
restic snapshots
restic restore latest --target ~/restore/system --include /home/<you>/<folder>
```

## 7. Check

- `./harness check` shows every part up and no secret missing.
- Home Assistant loads; Apple Home shows the bridged devices and cameras.
- `./harness backup all` finishes and each log says uploaded.
- `./harness notify "Test" "Restore finished"` reaches your phone.
