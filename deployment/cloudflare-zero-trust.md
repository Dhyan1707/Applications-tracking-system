# JCPL TalentHub — Private Access & Cloudflare Zero Trust Deployment Guide

## 1. Mandatory Private Network Controls

JCPL TalentHub must never be exposed directly to the public internet without an identity-aware perimeter:

1. **Cloudflare Zero Trust (Cloudflare Access):**
   - Place both the Next.js frontend (`talenthub.internal.jollyclamps.com`) and FastAPI backend (`api-talenthub.internal.jollyclamps.com`) behind Cloudflare Tunnel (`cloudflared`) with no public origin IP exposed.
   - Configure a Cloudflare Access Application policy:
     - **Action:** Allow
     - **Include:** Emails ending in `@jollyclamps.com` (explicit HR group membership in IdP)
     - **Require:** Hardware/TOTP MFA + Device Posture / Corporate VPN IP check (if required by JCPL IT).
   - Enable Cloudflare WAF managed rulesets and strict rate limiting.

2. **Search Engine Indexing Prevention:**
   - `frontend/src/app/robots.ts` disallows all crawlers (`Disallow: /`).
   - `frontend/next.config.mjs` and `frontend/src/middleware.ts` emit `X-Robots-Tag: noindex, nofollow, noarchive, nosnippet` on every response.
   - Backend emits `X-Robots-Tag: noindex, nofollow` via security headers middleware.

3. **Production Environment Checklist:**
   - `ENVIRONMENT=production`
   - `DEV_BOOTSTRAP_ENABLED=false`
   - `REQUIRE_MFA=true`
   - Disable OpenAPI `/docs` and `/redoc` in production (handled automatically when `ENVIRONMENT=production`).
   - Restrict `CORS_ORIGINS` strictly to the internal HTTPS origin.
