# Connectors: letting Claude do steps instead of the user

Use a connector or tool only after the user allowed it in onboarding (round 4). Before each change it makes outside the machine (a DNS record, a tunnel rule, an HA integration), say what it will change; for anything hard to undo, wait for an OK. Without a connector, give the user the same step by hand, one per message.

| Connector or tool | Use it for | Instead of the user |
|---|---|---|
| **Cloudflare** (MCP) | Create the A records for the private HTTPS names (proxy off, pointing at the Tailscale address); create the tunnel for AI control and set its ingress to the ha-mcp paths only, 404 for the rest; read back the result | Clicking through the Cloudflare dashboard. The DNS-challenge API token for Caddy still has to be created by the user (connectors can't hand out tokens) and saved with `harness secret`. |
| **Home Assistant** (ha-mcp, once HA runs) | Add integrations (Matter, MQTT, Wyoming, HomeKit Bridge), set the HomeKit include list, create helpers, floors, areas, labels, automations, dashboards and themes; check entity states | Clicking through Settings in HA. Follow ha-mcp's own best-practice skill. |
| **Browser automation** (Playwright, Chrome tools) | Consoles with no API: Google Cloud OAuth client, Uptime Kuma monitors, Scrypted plugins | Show the exact change and wait for an OK before every save; never type passwords the user hasn't stored themselves. |
| **GitHub CLI** (`gh`) | Create the user's private repo for their own changes, open issues upstream (ask first: public) | Using github.com |
| **1Password CLI** (service account, in Docker) | Read logins jobs need (e.g. the bus tracker's); store generated passwords if the account has Write | Copying secrets by hand |
| **Google Drive** (MCP) | Confirm the backup folders exist and hold recent files | Opening Drive. rclone still needs its own sign-in for the uploads. |

Never use a connector to move a secret through the chat; if a step needs a secret, the user pastes it into `harness secret`.
