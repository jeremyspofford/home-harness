# Home Assistant in Docker

```yaml
# ~/home-infra/services/homeassistant/compose.yaml
name: homeassistant
services:
  homeassistant:
    container_name: homeassistant
    image: ghcr.io/home-assistant/home-assistant:stable
    network_mode: host          # needed for discovery, HomeKit, Matter, mDNS
    restart: unless-stopped
    cap_add: [NET_ADMIN, NET_RAW]   # Bluetooth
    stop_grace_period: 60s
    environment: {TZ: "<Region/City>"}
    volumes:
      - ~/home-data/homeassistant:/config
      - /etc/localtime:/etc/localtime:ro
      - /run/dbus:/run/dbus:ro
    logging: {driver: json-file, options: {max-size: 10m, max-file: "5"}}
```

- On HA OS instead, skip Docker: apps (formerly add-ons) replace most containers here, and HA's own backup feature covers backups.
- Files under `/config` are root-owned; read/write via `docker exec` or sudo.
- The user does onboarding in the browser (`http://<host>:8123`): owner account, location, units. Ask them to then create a long-lived token (Profile -> Security) and save it with the secrets script as `home-assistant-token`.
- Rooms, voice and AI work best when HA is the **one** hub: integrate devices into HA (Matter, native integrations), then mirror outward to Apple Home, rather than the reverse.

## Verify
`curl -s -H "Authorization: Bearer $(cat ~/.config/home-secrets/home-assistant-token)" http://127.0.0.1:8123/api/` returns `{"message":"API running."}`.
