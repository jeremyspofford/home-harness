# AI control (HA-MCP) and local voice

## AI control with Claude
- Install **ha-mcp** inside HA (HACS integration/app per its docs); it serves an MCP endpoint at a webhook path and uses HA sign-in (OAuth).
- To use it from Claude on the web/phone, the endpoint must be reachable from the internet. Use a **Cloudflare Tunnel** (cloudflared container, token in the secrets folder) whose ingress passes **only** the ha-mcp webhook path, its OAuth paths, HA's login page and `/auth/token`, and returns 404 for everything else. HA then trusts proxy headers from 127.0.0.1 only (see `remote-access.md` for keeping Tailscale visitors local).
- The user adds the URL as a custom connector in Claude settings and signs in with an HA account. Consider a dedicated HA user for the AI, non-admin unless config changes are wanted.
- Expose to Assist (`conversation`) only the entities the AI and voice should control.

## Local voice
```yaml
services:
  whisper:
    image: rhasspy/wyoming-whisper:latest
    command: --model base-int8 --language en --beam-size 1
    ports: ["127.0.0.1:10300:10300"]
    volumes: [~/home-data/voice/whisper:/data]
    restart: unless-stopped
  piper:
    image: rhasspy/wyoming-piper:latest
    command: --voice en_US-amy-medium
    ports: ["127.0.0.1:10200:10200"]
    volumes: [~/home-data/voice/piper:/data]
    restart: unless-stopped
```
- Add two **Wyoming** integrations (127.0.0.1:10300 and :10200) and an Assist pipeline using them. For the conversation agent use HA's built-in one (fast, local) with an LLM fallback (OpenRouter/OpenAI/Anthropic integration) for free-form questions; the API key goes through the secrets script.
- Sentence-triggered automations ("good night", "we're up") give reliable fixed phrases.

## Verify
Ask Assist to toggle an exposed light by voice/text; from Claude, list entities and toggle one.
