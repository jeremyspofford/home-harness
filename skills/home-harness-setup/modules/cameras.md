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

## Alerts, live video and recordings in Home Assistant
One alert has to answer two questions: "who is there now?" and "what did I miss?". Tapping it opens live video on top of a recordings page, so closing the video leaves the recordings. Tested with Reolink cameras on a Reolink hub, HA 2026.12 and the iOS app 2026.12.

### Recordings page
Make a `cameras` subview on the phone dashboard and link it from the home view's camera section. Install Advanced Camera Card from the Marketplace. Per camera, add a heading, a **Watch live** shortcut and the card:

```yaml
- type: shortcut
  label: Watch live
  icon: mdi:video
  tap_action: {action: more-info, entity: camera.<name>}
- type: custom:advanced-camera-card
  cameras:
    - camera_entity: camera.<name>
      media: {type: folder, folders: [<name>-events]}
  folders:
    - id: <name>-events
      type: ha
      ha:
        path:
          - id: media-source://reolink/RES|<config_entry_id>|<channel>|sub
          - parsers: [{type: date, format: yyyy/M/d}]
            matchers: [{type: date, since: {days: 1}}]
          - matchers: [{type: title, regexp: "^(Person|Vehicle|Animal|Visitor|Package)$"}]
          - parsers: [{type: startdate, regexp: '^\d{1,2}:\d{2}:\d{2}', format: "HH:mm:ss"}]
  view: {default: folder}
```
- Browse `media-source://reolink` to get the real ids. Other brands have other folder trees.
- `view: folder` plays the newest trimmed event. The default clips view shows hour-long files for a camera that records non-stop.
- A hub can take about 2 seconds per lookup, so keep `since` at one day. Add a shortcut to the media browser for older days.
- The page must not start live video by itself: it wakes battery cameras.

### The alert
Take the picture first, then send:

```yaml
- action: camera.snapshot
  target: {entity_id: "{{ cam }}"}
  data: {filename: "/media/{{ pic }}"}   # pic: camera-alerts/<camera>-<minute>.jpg
  continue_on_error: true
- action: notify.mobile_app_<phone>
  data:
    title: "{{ what }} at {{ where }}"
    message: "Seen {{ now().strftime('%-I:%M %p') }}. Tap to watch live."
    data:
      image: "/media/local/{{ pic }}"
      url: "/<dashboard>/cameras?more-info-entity-id={{ cam }}"
      actions:
        - {action: URI, title: Watch live, uri: "/<dashboard>/cameras?more-info-entity-id={{ cam }}"}
        - {action: URI, title: Recordings, uri: "/<dashboard>/cameras"}
```
- Save pictures under `/media`, which needs a login. `/config/www` is readable by anyone who can reach HA.
- The minute in the file name makes names repeat every hour, so pictures never pile up.
- iOS app 2026.12.0 can hide the small picture on the banner (home-assistant/iOS #5998). Touch and hold still shows it.

### Talking
**Settings > System > Labs > Two-way audio** adds **Start talking** to live video when the camera supports it. It is a preview feature and needs HA opened over HTTPS (`remote-access.md`).

## Verify
Live view and a motion event recording show in the Home app.
For the alerts: send a test to the user's phone. Tap opens live video, closing it shows the recordings, touch and hold shows the picture, and the user's voice comes out of the camera.
