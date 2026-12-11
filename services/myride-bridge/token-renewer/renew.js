// Signs in to the My Ride K-12 website and prints the refresh token (stdout only).
const { chromium } = require('playwright');
(async () => {
  const email = process.env.MYRIDE_EMAIL, password = process.env.MYRIDE_PASSWORD;
  if (!email || !password) { console.error('missing login'); process.exit(2); }
  const b = await chromium.launch();
  try {
    const ctx = await b.newContext({ userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36' });
    const p = await ctx.newPage();
    await p.goto('https://myridek12.tylerapp.com/authentication/login', { timeout: 60000 });
    await p.waitForURL(/login\.myridek12\.tylerapp\.com\/login/, { timeout: 60000 });
    await p.getByLabel('Email address').fill(email);
    await p.getByLabel('Password', { exact: true }).fill(password);
    await p.getByRole('button', { name: 'Sign in' }).click();
    await p.waitForURL(u => u.hostname === 'myridek12.tylerapp.com' && !u.pathname.startsWith('/authentication'), { timeout: 60000 })
      .catch(async () => {
        const msg = await p.locator('[role=alert], .error, .text-danger').allInnerTexts().catch(() => []);
        throw new Error('sign-in did not finish; page: ' + new URL(p.url()).pathname + ' ' + msg.join(' ').slice(0, 200));
      });
    let token = null;
    for (let i = 0; i < 30 && !token; i++) {
      await p.waitForLoadState('load').catch(() => {});
      token = await p.evaluate(() => {
        for (const k of Object.keys(sessionStorage)) if (k.startsWith('oidc.user')) {
          try { const t = JSON.parse(sessionStorage[k]).refresh_token; if (t) return t; } catch {}
        }
        return null;
      }).catch(() => null);  // the page may still be navigating
      if (!token) await p.waitForTimeout(1000);
    }
    if (!token) throw new Error('signed in, but no refresh token found in the page');
    process.stdout.write(token);
  } finally { await b.close(); }
})().catch(e => { console.error(String(e.message || e)); process.exit(1); });
