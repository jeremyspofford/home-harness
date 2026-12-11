# Floors, rooms, labels, zones, phone alerts

- Ask for rooms by floor as free text. Create **floors** (Basement, First, Second...) and **areas** for every real room, including ones without devices yet. Outdoor areas get no floor (or an "Outside" floor if the user wants one).
- **Labels** cut across rooms: Security, Battery, Seasonal (e.g. Christmas), Kid-safe. Automations target labels/areas instead of entity lists, so new devices join automatically.
- **Zones**: Home plus places like work and school, for arrival/leaving automations. Coordinates are private; never put them in a repo.
- Remove or merge overlapping areas (e.g. "Downstairs" vs a floor) after checking what uses them.
- **Phone alerts**: the user installs the Home Assistant app and signs in; its `notify.mobile_app_<phone>` action is then available. Send a test push and ask them to confirm it arrived. Time-sensitive pushes: `data: {push: {interruption-level: time-sensitive}}`.

## Verify
"Turn off the lights upstairs" works in Assist; a test push arrives.
