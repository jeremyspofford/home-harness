---
name: home-harness-setup
description: Set up a "Home Harness" - Home Assistant as the single smart-home hub on an always-on Linux machine, with optional Apple Home sync, cameras in Apple Home, Matter, AI control, encrypted nightly backups, uptime alerts, an Apple Liquid Glass look, a wall-tablet kiosk, local voice and vault-managed secrets. Use when someone wants to build or extend a home server like this, asks to "set up my smart home hub", or wants Home Assistant synced with Apple Home. Starts with a checkbox onboarding and a confirmation before anything is installed.
---

# Home Harness setup

A Home Harness is one always-on machine where Home Assistant (HA) is the hub for every device, and everything else hangs off it: Apple Home mirrors it, an AI can control it, backups and monitoring keep it alive. Each part is optional. This skill asks what the user wants, confirms, then builds only that, one checked module at a time.

## Rules that hold throughout

- **Onboard first, build second.** Never install or change anything before the user has confirmed the summary in step 3.
- **Ask with checkboxes.** Use the AskUserQuestion tool: at most 4 questions per call and 2-4 options per question; `multiSelect: true` wherever choices combine. Put the recommended option first with "(Recommended)". The user can always type "Other".
- **Secrets never pass through the chat.** Tokens and passwords go into a hidden-prompt script the user runs in a real terminal (a `!` command in Claude Code has no keyboard input, so `read -s` fails silently), or into a web form. Store them in one private folder, mode 600 (see `modules/secrets.md`).
- **One console step per message** when the user must click through a website or app. Wait for "done", then verify from the machine before the next step.
- **Verify every module** with the check in its file before calling it done; report failures as they are.
- **Simplest setup that works.** Plan every credential and account the chosen modules need up front, and reuse them (one Google OAuth client, one tunnel, one secrets folder).
- **Keep private things private.** Never write the user's address, coordinates, tokens, account IDs or family names into anything public.
- **Confirm before outward-facing or hard-to-reverse actions** even after onboarding: publishing a repo, opening a port to the internet, deleting data.

## Step 1: Learn the starting point

Before asking, look (read-only) at what exists, if you are on the machine: `docker ps`, `uname -a`, `tailscale status`, whether HA already runs and how (Container, OS, Supervised), free disk, `rclone listremotes`. Skip questions the machine already answers, and mention what you found.

## Step 2: Onboarding questions

Ask in rounds. Adapt wording to what step 1 found; drop options that are already done.

**Round 1 - the basics** (single-select each):
1. "Where will Home Assistant run?" - *A Linux machine with Docker (Recommended)* / *Home Assistant OS (Green, Yellow, Pi or VM)* / *It already runs; extend it*.
2. "Do you use Apple Home (iPhone Home app, Siri)?" - *Yes, with a home hub (Apple TV or HomePod)* / *Yes, no home hub* / *No*.
3. "How should you reach it away from home?" - *Tailscale, private (Recommended)* / *Home Assistant Cloud (Nabu Casa)* / *Only at home*.
4. "Where should backups go?" - *Google Drive (Recommended)* / *Another cloud rclone supports* / *A USB disk or NAS* / *No backups*.

**Round 2 - what to set up** (`multiSelect: true` each):
1. "Apple and devices" - *Show HA devices in Apple Home* / *Cameras in Apple Home (Scrypted)* / *Matter devices shared from Apple Home* / *Phone push alerts (HA app)*.
2. "Keeping it alive" - *Nightly encrypted backups of HA* / *Whole-machine backup* / *Uptime monitoring with phone alerts* / *A written restore guide*.
3. "Look and use" - *Apple Liquid Glass theme* / *Wall tablet kiosk dashboard* / *System health dashboard* / *Floors, rooms and labels tidy-up*.
4. "Extras" - *AI control (Claude via HA-MCP)* / *Local voice assistant* / *Secrets in a 1Password vault* / *Private HTTPS name (own domain)*.

**Round 3 - follow-ups**, only for what was picked, for example: which AI/LLM for voice, whether the domain is on Cloudflare, which phone gets alerts, the rooms on each floor (ask as free text).

## Step 3: Confirm

Show one short summary: each chosen module, what it installs or changes, what the user will need to do by hand (accounts, pairing codes, app taps), and anything chosen that conflicts or needs a prerequisite (e.g. cameras in Apple Home needs Apple Home; AI control from outside needs a tunnel or HA Cloud). Then ask with AskUserQuestion: *Build it* / *Change something* / *Cancel*. Loop back to the right round on "Change something".

## Step 4: Build in this order

Do only the chosen modules, in this order, each verified before the next. Read the module file before starting it.

| Order | Module | File |
|---|---|---|
| 1 | Layout, secrets folder, optional 1Password vault | `modules/secrets.md` |
| 2 | Home Assistant in Docker | `modules/home-assistant.md` |
| 3 | Remote access and private HTTPS | `modules/remote-access.md` |
| 4 | Floors, rooms, labels, zones; phone app alerts | `modules/organize.md` |
| 5 | Apple Home sync (HomeKit Bridge) and Matter | `modules/apple-home.md` |
| 6 | Cameras in Apple Home (Scrypted) | `modules/cameras.md` |
| 7 | Backups (per app, whole machine, restore guide) | `modules/backups.md` |
| 8 | Uptime monitoring and health dashboard | `modules/monitoring.md` |
| 9 | Liquid Glass theme and kiosk dashboard | `modules/dashboards.md` |
| 10 | AI control (HA-MCP) and local voice | `modules/ai-and-voice.md` |

Keep every compose file in one git repo (private) such as `~/home-infra/services/<name>/compose.yaml`, and app data in one data folder such as `~/home-data/<name>`. Paths in the module files use those two names; replace them with the user's.

## Step 5: Hand over

Finish with: what now runs and where, what was verified, what still needs the user (with the single next step), and where the restore guide is. If the user wants, save a short to-do of open items.

## Working inside Home Assistant

If an HA MCP server (e.g. ha-mcp) is connected, use it for anything inside HA and follow its best-practice skill. Otherwise use HA's REST/WebSocket API with a long-lived token from the secrets folder. Never edit `.storage/` files by hand.
