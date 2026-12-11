# Apple Home sync and Matter

## HomeKit Bridge (HA -> Apple Home)
- Add the **HomeKit Bridge** integration in bridge mode with an **include list** of entities (`filter.include_entities`), not whole domains: Apple Home stays tidy and each addition is deliberate.
- The user scans the pairing code from HA's notification in the Home app (Add Accessory -> More options). One step per message.
- A home hub (Apple TV/HomePod) is needed for remote access and automations in Apple Home.

### What shows up how (learned the hard way)
- **Scripts become momentary switches that always show "on".** For anything the family toggles, expose a real on/off entity: a **switch group helper** (any-on) of plugs, or a template switch, instead of a script.
- **Sensors get no tile in the room in current iOS Home.** Occupancy and motion sensors appear only as **status buttons at the top of the room** ("Motion - Not Detected"). Tell the user where to look before assuming it failed.
- **Motion** device class lets each person turn on Apple's own **Activity Notifications** for it (no Shortcuts, no HA app). Use `device_class: motion` (HA "Show as") for "something is happening" alerts meant for family members.
- Apple Home keeps the **name it got when first added**; renaming in HA later doesn't change it. Name entities well before exposing, or rename in the Home app.
- To make Apple Home re-read one accessory (type change, stuck), call `homekit.reset_accessory` for that entity.
- New accessories land in **Default Room**; the user moves them.
- Verify without the phone: `avahi-browse -rpt _hap._tcp` shows the bridge's `c#` config number rising after changes, and with debug logging on `pyhap`, the hubs' `GET /accessories` response lists the accessory.

### Apple Home features the family uses
If the user wants a partner to use Apple Home only (no Shortcuts), build HA scripts/automations for the logic and expose a switch or group for the manual control; Apple Home scenes and automations can then use it natively.

## Matter (Apple Home devices -> HA)
```yaml
services:
  matter-server:
    image: ghcr.io/home-assistant-libs/python-matter-server:stable
    container_name: matter-server
    network_mode: host
    restart: unless-stopped
    security_opt: [apparmor:unconfined]
    volumes: [~/home-data/matter-server:/data, /run/dbus:/run/dbus:ro]
```
- Add HA's **Matter** integration pointing at `ws://127.0.0.1:5580/ws`.
- For each device already in Apple Home: Home app -> device -> settings -> **Turn On Pairing Mode** gives a code; add it in HA (Settings -> Devices -> Add -> Matter, "already in use by another app"). Thread devices need a Thread border router (HomePod mini / Apple TV 4K do this).
- Back up `/data` of matter-server: losing it means re-pairing every Matter device.

## Verify
Each exposed entity appears in the Home app and toggles both ways; Matter devices respond from HA.
