# Caddy with the Cloudflare DNS module, so certificates for your names
# can be issued and renewed by DNS challenge (no public port needed).
FROM caddy:2-builder AS builder
RUN xcaddy build --with github.com/caddy-dns/cloudflare

FROM caddy:2
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
