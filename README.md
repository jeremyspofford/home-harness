# Home Harness

A configurable home server built around Home Assistant, plus a Claude Code skill that sets it up with you. One always-on Linux machine runs Home Assistant as the hub for every device; everything else is optional and built on top of it.

The code is shared; **your install is one file**, `harness.env`, which holds everything personal (paths, domain names, which parts run) and never leaves your machine.

| Pick any of | What you get |
|---|---|
| Apple Home sync | Home Assistant devices in the Home app and Siri, through the HomeKit Bridge |
| Cameras in Apple Home | Scrypted, with HomeKit Secure Video |
| Matter | Devices already in Apple Home shared into Home Assistant |
| AI control | Claude controls the house through ha-mcp, behind a locked-down Cloudflare Tunnel |
| Backups | Nightly encrypted archives per app, a whole-machine restic backup, and a restore guide |
| Music everywhere | Music Assistant: your streaming services on Sonos, AirPlay and Cast speakers, from Home Assistant |
| Uptime alerts | Uptime Kuma and a System dashboard, with pushes to your phone |
| Liquid Glass look | An Apple-style frosted-glass theme, applied per dashboard |
| Kiosk | A wall-tablet dashboard: calendar, weather, quick controls |
| Local voice | Whisper and Piper on your machine, with an LLM fallback |
| Secrets | A private secrets folder, optionally mirrored to a 1Password vault for agents |

## What it looks like

These are from a demo house with made-up people and devices.

**Family kiosk** (Liquid Glass theme, light and dark): the school bus, weather, today's events, to-do and shopping lists, and the main switches.

![Kiosk, light](docs/screenshots/kiosk-today-light.jpg)
![Kiosk, dark](docs/screenshots/kiosk-today-dark.jpg)

**Everyone's week**, one colour per person:

![Week planner](docs/screenshots/kiosk-week.jpg)

**Home controls:**

![Home controls](docs/screenshots/home-controls.jpg)

**System dashboard**, for the server itself:

![System dashboard](docs/screenshots/system.jpg)

## What's in it

```
harness               the command: init, check, up, down, status, backup, cron, secret, ...
harness.env.example   every setting, documented; copy to harness.env
services/<part>/      Docker Compose templates filled in from harness.env
scripts/backup/       nightly backups: Home Assistant, Scrypted, setup, whole machine
scripts/secrets/      save a secret without showing it; mirror secrets to 1Password
docs/RESTORE.md       rebuilding a dead machine from the backups
skills/               the Claude Code skill that walks you through it
```

Parts: `homeassistant` `scrypted` `matter-server` `uptime-kuma` `music-assistant` `voice` `home-proxy` `cloudflared` `mosquitto` `myride-bridge` (school bus tracking for districts on My Ride K-12).

## Use it without Claude

```sh
git clone https://github.com/jeremyspofford/home-harness ~/home-harness && cd ~/home-harness
./harness init        # creates harness.env: fill it in
./harness init        # creates the folders
./harness check       # lists missing secrets and how to get each
./harness up          # starts every part in HH_MODULES
./harness install-restic && ./harness cron --install   # nightly backups
```

## Use it with Claude

The skill does the same steps with you:

1. **Onboarding.** Claude looks at what's already on the machine, then asks a few rounds of checkbox questions about what you want.
2. **Confirmation.** It shows what it will install and what you'll need to do by hand, and waits for *Build it*.
3. **Build.** One part at a time, each checked before the next. When you need to click something in a website or the Home app, it gives you one step at a time. Passwords and tokens never go through the chat: you paste them into a hidden prompt on the machine.

## Install

In Claude Code:

```
/plugin marketplace add jeremyspofford/home-harness
/plugin install home-harness@home-harness
```

Or copy `skills/home-harness-setup` into `~/.claude/skills/`.

Then ask Claude: *"Set up my home harness."* It clones this repo onto the machine if needed.

## Needs

- An always-on Linux machine with Docker (or Home Assistant OS, for a smaller set of parts)
- For Apple Home: an iPhone, ideally with an Apple TV or HomePod as a home hub
- For backups: a Google Drive (or another cloud rclone supports)
- For a private HTTPS name or AI control from anywhere: a domain on Cloudflare

## Status

Built from one real home's setup and written to be general. It has not yet been run from scratch on a fresh machine, so expect rough edges and please open an issue when you hit one.

## License

MIT
