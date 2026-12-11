# Liquid Glass theme and kiosk dashboard

## Theme
- Copy `../assets/liquid-glass.yaml` to `/config/themes/` and make sure `configuration.yaml` has `frontend: themes: !include_dir_merge_named themes`; reload themes.
- **Apply per dashboard view** (`theme: Liquid Glass` on the view), not as the app-wide default, so admin pages stay plain and readable.
- The glass needs something behind it: the theme brings a colourful gradient background; Bubble Card and Mushroom (HACS) pick up its radius variables.

## Kiosk dashboard (wall tablet)
- HACS cards that work well: `kiosk-mode` (hide header/sidebar), `lovelace-wallpanel` (screensaver), `hass-swipe-navigation` (swipe between views), a calendar card (`week-planner-card` or `calendar-card-pro`), `clock-weather-card`, Bubble Card.
- Views: **Today** (clock-weather, today's calendar, quick toggles, a conditional card for live things like a school bus), **Week**, **Cameras** (snapshots, never a live doorbell feed unless asked).
- Create a non-admin HA user for the tablet; save its login with the secrets script. Fully Kiosk Browser (Android) or Guided Access (iPad) keeps it on the dashboard.
- Conditional sections (`visibility`) keep the screen calm: show a card only while it matters.
- Custom card editors can break after HA frontend updates. Toggles with no labels (Week Planner, Bubble Card) come from HA dropping `<ha-formfield>`: copy `services/homeassistant/www/ha-formfield-shim.js` to `/config/www/` and add `/local/ha-formfield-shim.js` as a dashboard resource (module). It steps aside if HA brings the element back.

## Verify
Screenshot the dashboard (headless browser with a kiosk login, or ask the user for a photo) in light and dark mode.

## Home dashboard layout
- One section per room, named after the room, holding everything in it: lights, plugs, speakers. Don't make a "Plugs" section; people look for a lamp by where it is.
- A **Whole House** section at the top for things that span rooms: Good Morning and Good Night buttons, and a group such as all the holiday lights.
- Plugs and lights toggle on tap and open details on hold. Names stay short enough not to be cut off on a phone; use `columns: 12` for a long one.
- After adding any device, put it on the dashboards too, then compare every `light` and `switch` the user controls with what the dashboards show. A device that is only in the device list looks missing to the user.

## Good Morning and Good Night
- Two scripts, `script.good_morning` and `script.good_night`, started by a schedule, a voice sentence and a dashboard button, so the steps live in one place.
- Good Night turns the lights off and lowers the heat; Good Morning does the reverse. Target lights by label, so adding one needs no edit.
- Keep the two temperatures in `input_number` helpers so the user can change them without opening the script.
- Skip any thermostat that is off or in Eco, and set `continue_on_error: true` on each device step so one offline plug doesn't stop the heat.
- Leave outdoor security lights out of both unless asked.
