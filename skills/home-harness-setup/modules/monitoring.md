# Uptime monitoring and health dashboard

## Uptime Kuma
```yaml
services:
  uptime-kuma:
    container_name: uptime-kuma
    image: louislam/uptime-kuma:2
    network_mode: host
    restart: unless-stopped
    environment: {UPTIME_KUMA_HOST: 127.0.0.1, UPTIME_KUMA_PORT: "3001"}
    volumes: [~/home-data/uptime-kuma:/app/data]
```
- Listens on 127.0.0.1 only; publish it through the Tailscale HTTPS proxy (`remote-access.md`) as e.g. `status.example.com`.
- The user creates the admin login in the browser; save it with the secrets script.
- Monitors: HA (`/api/` with token, or the web page), each container's port, Scrypted, the proxy names, any game/media servers, and the internet (a ping).
- Alerts: the **Home Assistant** notification type with a long-lived token, calling the phone's `mobile_app_*` notify, so alerts use the same app. Send a test.

## Host health in HA
- **System Monitor** integration: CPU, memory, disk, temperature, uptime.
- Automations: disk above 85%, high temperature for 10 minutes, a backup job's failure notification.
- A **System** dashboard (admin-only, sidebar): health tiles, 24 h history graphs, a link to the status page, and the alert automations' on/off tiles.

## Verify
Stop a test container briefly: Kuma marks it down and the phone gets the push; start it again.
