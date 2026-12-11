# The upstream bridge with local fixes, listed in apply-patches.js. The build
# fails if upstream changed a patched line, so a fix is never silently lost;
# drop a fix once upstream has it.
FROM ghcr.io/legrego/myride-ha-bridge:latest
USER root
COPY apply-patches.js /tmp/apply-patches.js
RUN node /tmp/apply-patches.js && rm /tmp/apply-patches.js
USER bridge
