# Beelink specific restore notes, Dec 18, 2026

Supplements docs/RESTORE.md with the facts of this machine, verified read only by Muse on Dec 18, 2026. RESTORE.md is the procedure. This file is the machine specific facts it needs.

## Machine facts
- Host mini-pc, user jeremy, Tailscale name mini-pc.
- OS: Pop!_OS 24.04 LTS, kernel 6.18.7-76061807-generic.
- Installer USB location: NOT recorded. Jeremy to write where the Pop!_OS 24.04 installer USB is kept. Until then, step 1 of any rebuild includes making one.
- Disk 460GB, about 30% used Dec 18, 2026. RAM 15GB.
- App folder: ~/workspace/home-harness. Data root and other paths are in harness.env (HH_DATA, HH_SECRETS, HH_BACKUPS, HH_LOGS).
- Home Assistant config: ~/homebridge-data/homeassistant (this is HH_DATA/homeassistant, legacy folder name).

## Network fact, action needed
- The box does NOT set its own address. Netplan is dhcp4: true and the lease for 192.168.0.245 is dynamic.
- So 192.168.0.245 survives only if the TP-Link BE9300 has a DHCP reservation for this box, which is unconfirmed.
- On a rebuild, either set that reservation on the router for the new box's MAC, or follow RESTORE.md step 4 and set Scrypted's server address to the new IP, and update anything pointing at 192.168.0.245.
- Recommended: set the DHCP reservation now, while nothing is broken, and record it here.

## Backups
- Cron: 03:35 secrets pull, 03:40 Scrypted, 03:50 Home Assistant, 03:55 setup, 04:30 whole system (restic).
- Upload: rclone encrypted remote gdrive-crypt, folders Home Assistant, Scrypted, Setup.
- Recovery key: the two rclone crypt passwords live in Jeremy's personal password manager (see RESTORE.md, What you need). They are not in this repo.
- Exact HA restore commands are in the header of scripts/backup/homeassistant.sh and in RESTORE.md section 3.
- Known gap: no Dec 17, 2026 backup landed after a 06:34 reboot, and nothing alerted. Closed by the 05:00 check below.

## Secrets
- Secrets are Secure Notes in the 1Password vault named in HH_OP_VAULT (comment in harness.env: Agents - Home). Pull: ./harness secrets pull. Names only in this file, never values.
- Cloudflare Tunnel is token based: TUNNEL_TOKEN sits in $HH_SECRETS/cloudflared.env, so it comes back with the secrets pull. If the token is ever lost, reissue it in the Cloudflare dashboard for the same tunnel and save it back to 1Password. The tunnel exposes only the ha-mcp endpoint, per services/cloudflared/compose.yaml.

## 05:00 backup alert, added Dec 18, 2026
- scripts/backup/check-ha-backup.sh runs from cron at 05:00 daily.
- It checks ~/home-backups/homeassistant for a file dated today. If none, it calls scripts/notify.sh, which posts a Home Assistant sidebar notification and a push to HH_NOTIFY_SERVICE (Jeremy's iPhone 14 Pro).
- Test it any time: scripts/backup/check-ha-backup.sh ; echo $?

## Test restore, still owed
1. Restore onto the Dell in a VM, or a spare box, without touching the live Beelink.
2. Time it. Target: Home Assistant answering within 1 hour.
3. Fix RESTORE.md and this file in the same pass for anything wrong or missing.
4. Not done as of Dec 18, 2026. Until it is done, this plan is untested.
