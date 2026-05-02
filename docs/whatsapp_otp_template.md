# WhatsApp OTP — promote from free-form text to AUTHENTICATION template

While the WhatsApp number is Meta's test number, the backend sends OTP
codes as free-form text inside the 24h customer-service window (with a
`hello_world` template fallback to open the window cold). That works
for one tester but is fragile for real users — anyone outside the
window gets a "Hello World" message before the actual code.

The right path: a Meta-approved AUTHENTICATION template. AUTH templates
work cold (no window required), are pre-approved by Meta in minutes,
and are the only path supported in production.

This doc is the runbook for the migration. Code is already wired —
just env vars + Meta dashboard work, no deploy needed beyond updating
`/opt/myoning-storefront-api/source/.env.prod`.

## Step 1 — create the template in Meta dashboard

1. Open [Meta Business Manager](https://business.facebook.com/wa/manage/message-templates) → WhatsApp Manager → Message Templates.
2. **Create Template**.
3. Fill:
   - **Category**: Authentication
   - **Name**: `myoning_otp`
   - **Languages**: Spanish (es) — add others later if needed
4. The Authentication category renders a fixed body — Meta only lets
   you toggle a couple of options. Set:
   - **Code delivery**: Copy code
   - **Add security recommendation**: yes
   - **Add expiration warning**: yes, 5 minutes
5. Submit. AUTH templates usually approve in under an hour.

## Step 2 — flip the env var

Once the template status is **Approved**, on the VPS:

```bash
ssh root@<VPS_IP>
nano /opt/myoning-storefront-api/source/.env.prod
# add or update:
WHATSAPP_OTP_TEMPLATE=myoning_otp
WHATSAPP_OTP_TEMPLATE_LANG=es
# save, then:
systemctl restart myoning-storefront-api.service
```

The adapter (`MyoningApi.Whatsapp.send_otp/2`) auto-detects the env
var — when present, it sends the template; when absent it falls back
to the test-number free-form path.

## Step 3 — smoke test

```bash
curl -sS -X POST https://api.myoning.com/api/auth/request-otp \
  -H "Content-Type: application/json" \
  -d '{"phone":"+56912345678"}'
```

The phone (still in the recipient allowlist while we use the test
number) should receive a clean WhatsApp template with the code as a
copy-button. No "Hello World" wakeup, no fallback messages.

## When promoting to a real production phone

Two more changes after a real phone is provisioned and verified by
Meta:

1. Update `WHATSAPP_PHONE_NUMBER_ID` in `.env.prod` to the new number's
   id (and rotate `WHATSAPP_ACCESS_TOKEN` to a System User token tied
   to the production WABA).
2. Re-create `myoning_otp` under the production WABA (templates are
   per-WABA), wait for approval, restart.

The recipient allowlist disappears with a real production number, so
any `+countrycode...` phone can receive OTPs at that point.
