# Music Assistant

One music library and player for streaming services (Spotify, Apple Music, YouTube Music, Tidal and others), radio and local files, playing on Sonos, AirPlay, Cast and DLNA speakers.

1. Add `music-assistant` to `HH_MODULES`, then `harness up music-assistant`.
2. Straight away: `services/music-assistant/create-admin.sh NAME`. Until an account exists anyone on the network can create it. The password is saved in `music-assistant.env` in the secrets folder; `harness secrets push music-assistant.env` copies it to 1Password.
3. Home Assistant discovers the server (Settings > Devices & services > Music Assistant). Confirm and sign in with that account.
4. Every Sonos or AirPlay speaker now has two entities: its own and Music Assistant's. Disable TVs in Music Assistant (Settings > Players), give the new entities clear IDs such as `media_player.music_kitchen`, and expose only one of each pair to Assist and HomeKit.
5. The user signs in to their music service in Music Assistant (Settings > Music providers). This is theirs to do; don't ask for the password.
6. Dashboard: the Sonos card (`custom:sonos-card`) with `entityPlatform: music_assistant` gives players, queue, grouping and search. Switch an existing Sonos card only after a music service is connected, because Sonos favourites are not shown in this mode.

It needs host networking: it finds speakers by multicast, and they fetch the audio from this machine on port 8097.

## Verify
Every speaker shows in Music Assistant, and a track started there plays on one (ask first: it makes noise).
