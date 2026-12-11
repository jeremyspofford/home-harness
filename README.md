# Home Harness

A Claude Code skill that sets up a **Home Harness**: one always-on Linux machine where Home Assistant is the hub for every device, and everything else is optional and built on top of it.

| Pick any of | What you get |
|---|---|
| Apple Home sync | Home Assistant devices in the Home app and Siri, through the HomeKit Bridge |
| Cameras in Apple Home | Scrypted, with HomeKit Secure Video |
| Matter | Devices already in Apple Home shared into Home Assistant |
| AI control | Claude controls the house through ha-mcp, behind a locked-down Cloudflare Tunnel |
| Backups | Nightly encrypted archives per app, a whole-machine restic backup, and a restore guide |
| Uptime alerts | Uptime Kuma and a System dashboard, with pushes to your phone |
| Liquid Glass look | An Apple-style frosted-glass theme, applied per dashboard |
| Kiosk | A wall-tablet dashboard: calendar, weather, quick controls |
| Local voice | Whisper and Piper on your machine, with an LLM fallback |
| Secrets | A private secrets folder, optionally mirrored to a 1Password vault for agents |

## How it works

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

Then ask Claude: *"Set up my home harness."*

## Needs

- An always-on Linux machine with Docker (or Home Assistant OS, for a smaller set of parts)
- For Apple Home: an iPhone, ideally with an Apple TV or HomePod as a home hub
- For backups: a Google Drive (or another cloud rclone supports)
- For a private HTTPS name or AI control from anywhere: a domain on Cloudflare

## Status

Built from one real home's setup and written to be general. It has not yet been run from scratch on a fresh machine, so expect rough edges and please open an issue when you hit one.

## License

MIT
