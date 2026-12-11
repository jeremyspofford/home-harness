# Remote access and private HTTPS

## Tailscale (recommended)
Install on the server and the user's phones/laptops, same account. HA is then at `http://<tailscale-name>:8123`. Nothing is opened to the internet.

## Private HTTPS name (optional, needs a domain on Cloudflare)
Caddy with the Cloudflare DNS module issues real certificates by DNS challenge, bound to the Tailscale address only:

```dockerfile
FROM caddy:2-builder AS builder
RUN xcaddy build --with github.com/caddy-dns/cloudflare
FROM caddy:2
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
```
```caddyfile
{ auto_https disable_redirects }
ha.example.com {
	bind <tailscale-ip>
	tls { dns cloudflare {env.CLOUDFLARE_API_TOKEN} }
	reverse_proxy 127.0.0.1:8123 { header_up -X-Forwarded-For }
}
```
- DNS: an A record `ha.example.com -> <tailscale-ip>`, proxy **off** (grey cloud). It resolves publicly but only Tailscale devices can reach it.
- Cloudflare API token: Zone -> DNS -> Edit, for that one zone only. Save as `cloudflare-dns.env` (`CLOUDFLARE_API_TOKEN=...`) via the secrets script.
- HA needs `http: use_x_forwarded_for: true` and `trusted_proxies: [127.0.0.1]` in `configuration.yaml`.
- Stripping `X-Forwarded-For` keeps Tailscale visitors counted as local; drop that line if you want HA to see their 100.x address.
- Add the same pattern for other pages (status page, etc.).
- If another Caddy runs on the host, put `admin off` in one of them.

## Verify
From a Tailscale device, `https://ha.example.com` loads with a valid certificate; from outside Tailscale it does not connect.
