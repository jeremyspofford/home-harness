# Headless browser that signs in to the My Ride K-12 website and prints a
# refresh token for the bus bridge (Tyler turned off direct password sign-in).
FROM mcr.microsoft.com/playwright:v1.62.1-noble
WORKDIR /app
RUN npm init -y >/dev/null && npm install --omit=dev playwright@1.62.1 >/dev/null
COPY renew.js /app/renew.js
USER pwuser
ENTRYPOINT ["node", "/app/renew.js"]
