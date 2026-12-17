# JCPL TalentHub — Enterprise Applicant Tracking System

**Tagline:** Intelligent Recruitment. Simplified.  
**Organization:** Jolly Clamps Private Limited (JCPL)  
**Access Policy:** Strictly private internal HR system. No public access, no candidate portal, no public registration.

---

## Architecture Summary

- **Frontend:** Next.js (App Router), TypeScript, Tailwind CSS, Shadcn-style UI, Lucide Icons, React Hook Form, Zod, TanStack Query, TanStack Table.
- **Backend:** Python FastAPI, Pydantic v2, Celery + Redis background workers.
- **Database & Auth:** Supabase PostgreSQL (27 normalized tables + Row Level Security), Supabase Auth (invite-only + TOTP MFA), Supabase Private Storage (signed URLs).
- **Integrations:** Sandbox/Mock defaults for Email, WhatsApp Business Cloud API, Naukri, and LinkedIn until official JCPL IT & vendor credentials are configured.

---

## Quick Start (Local Development)

1. **Copy environment template:**
   ```bash
   cp .env.example .env
   ```
   Fill in your Supabase project credentials (`NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_JWT_SECRET`, `DATABASE_URL`).

2. **Apply Database Migrations & Development Seed:**
   Run the SQL files in `database/migrations/` in order (`001_initial_schema.sql`, `002_rls_policies.sql`, `003_indexes_and_functions.sql`) against your Supabase PostgreSQL instance, followed by `database/seeds/001_dev_seed.sql` (development only).

3. **Start with Docker Compose:**
   ```bash
   docker compose up --build
   ```
   - Frontend: `http://localhost:3000`
   - Backend API Docs (dev only): `http://localhost:8000/api/v1/docs`

4. **First Development Admin Bootstrap:**
   With `ENVIRONMENT=development` and `DEV_BOOTSTRAP_ENABLED=true`, create the first `HR_ADMIN` account via the secured bootstrap endpoint (`POST /api/v1/auth/dev-bootstrap`) using `X-Dev-Bootstrap-Token` matching `DEV_BOOTSTRAP_TOKEN` in `.env`. Never enable this in production.

---

## Project Documentation

- [Implementation Plan & Checklist](documentation/01-IMPLEMENTATION-PLAN.md)
- [System & Security Architecture](documentation/02-SYSTEM-ARCHITECTURE.md)
- [Database Schema & ER Diagram](documentation/03-DATABASE-SCHEMA-AND-ERD.md)
- [Cloudflare Zero Trust & Deployment Notes](deployment/cloudflare-zero-trust.md)
