# Cameras in Apple Home (Scrypted)

Scrypted gives HomeKit Secure Video-grade camera support, better than HA's HomeKit camera bridge.

```yaml
services:
  scrypted:
    container_name: scrypted
    image: ghcr.io/koush/scrypted:latest
    network_mode: host
    restart: unless-stopped
    environment: [SCRYPTED_DOCKER_AVAHI=true]
    volumes:
      - ~/home-data/scrypted:/server/volume
      - ~/home-data/avahi:/etc/avahi
```
- The user opens `https://<host>:10443`, creates the admin login, installs the camera-brand plugin (e.g. Reolink, UniFi) and the **HomeKit** plugin, then adds each camera. One step per message.
- Prefer the camera's own RTSP sub-stream for remote viewing and the main stream for recording; for battery or hub-connected cameras follow the plugin's notes.
- Each camera pairs to Apple Home separately (or through the Scrypted bridge); a home hub is required for HomeKit Secure Video.
- HA can show the same cameras through the brand's own HA integration. Never place a live doorbell picture on a shared dashboard unless the user asks.
- Optional: an HTTPS proxy over Tailscale for Scrypted's web UI, same pattern as `remote-access.md`.

## Verify
Live view and a motion event recording show in the Home app.
