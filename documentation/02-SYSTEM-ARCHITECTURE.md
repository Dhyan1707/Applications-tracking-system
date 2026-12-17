# JCPL TalentHub — System & Security Architecture

## 1. High-Level System Architecture

```mermaid
flowchart TB
    subgraph Perimeter["Corporate Network / Perimeter Security"]
        HR["Authorized HR Staff (HR Admin / HR Executive)"]
        CF["Cloudflare Zero Trust / Corporate VPN + WAF"]
        HR --> CF
    end

    subgraph FrontendTier["Frontend Tier (Next.js App Router + TypeScript)"]
        MW["Next.js Edge Middleware (Private Auth Check + X-Robots-Tag: noindex)"]
        UI["Enterprise UI (Tailwind + Shadcn + TanStack Table/Query)"]
        CF --> MW --> UI
    end

    subgraph BackendTier["Backend Tier (Python FastAPI + Pydantic)"]
        API["FastAPI REST API (/api/v1)"]
        SEC["Security Guard (JWT + MFA AAL2 + Allowlist + Active Check + RBAC)"]
        AUD["Append-Only Audit Logger"]
        API --> SEC --> AUD
    end

    subgraph AsyncTier["Background Processing Tier"]
        RED["Redis Broker & Rate-Limit Store"]
        CEL["Celery Workers (Resume Parsing, OCR, ATS Scoring, Bulk Import, Notifications)"]
        RED <--> CEL
    end

    subgraph DataTier["Supabase Data & Storage Tier (Private)"]
        AUTH["Supabase Auth (Invite-Only + TOTP MFA)"]
        PG["Supabase PostgreSQL (27 Normalized Tables + RLS)"]
        STOR["Supabase Private Storage (Resumes & Offer PDFs via Signed URLs)"]
    end

    subgraph Integrations["External & Mock Integrations (Server-Side Only)"]
        MAIL["Email Provider (Mock / MS Graph / Gmail API)"]
        WA["WhatsApp Business Cloud API (Mock / Meta)"]
        AI["Optional OpenAI API (Isolated Untrusted-Text Boundary)"]
        PORTALS["Naukri & LinkedIn Adapters (Awaiting Official API Approval)"]
    end

    UI -->|"HTTPS + Bearer JWT"| API
    UI <-->|"Auth + MFA Session"| AUTH
    API <-->|"Parameterized Queries / Service Scope"| PG
    API <-->|"Short-Lived Signed URLs"| STOR
    API -->|"Enqueue Jobs"| RED
    CEL --> PG
    CEL --> STOR
    CEL --> MAIL
    CEL --> WA
    CEL --> AI
    API --> PORTALS
```

---

## 2. Defense-in-Depth Security Controls

1. **Zero Public Surface:**
   - Next.js middleware blocks unauthenticated requests to every route except `/login` and `/forgot-password`.
   - `robots.txt` (`Disallow: /`) and HTTP header `X-Robots-Tag: noindex, nofollow, noarchive` prevent search engine indexing.
   - Public sign-up routes do not exist in UI or API.
2. **Identity, MFA, and Immediate Revocation:**
   - Supabase Auth handles password hashing (Argon2/bcrypt), invite-only onboarding, and TOTP Multi-Factor Authentication.
   - Every backend request verifies the Supabase JWT signature, checks `aal2` MFA status (configurable via `REQUIRE_MFA` for strict production enforcement), verifies the user's email exists in `hr_users`, and verifies `is_active = true` and `revoked_at IS NULL`. Disabling a user in `hr_users` revokes API and RLS access immediately.
3. **Database Row Level Security (RLS):**
   - RLS is enabled on **all** application tables.
   - Helper PostgreSQL functions `public.is_active_hr_user()` and `public.is_hr_admin()` check `auth.uid()` against `hr_users` (`is_active = true`).
   - `audit_logs` permits `INSERT` for authenticated system/API actions and `SELECT` exclusively for `HR_ADMIN` — `UPDATE` and `DELETE` are blocked by database triggers and RLS.
4. **Prompt Injection & Untrusted Document Isolation:**
   - Uploaded PDF/DOCX text is treated strictly as untrusted data. Optional LLM calls place extracted text inside explicit delimited data blocks with zero tool-calling or DB-write permissions; outputs are strictly validated via Pydantic schemas before HR confirmation.
5. **Private File Storage:**
   - Resume and offer letter buckets are private (`public = false`). Files are accessed only through short-lived signed URLs generated after server-side RBAC checks and logged to `audit_logs`.
6. **Secret Separation:**
   - `SUPABASE_SERVICE_ROLE_KEY`, database credentials, email OAuth secrets, WhatsApp tokens, and AI keys reside strictly in backend/worker environment variables or secret managers — never in `NEXT_PUBLIC_*` or database `settings`.

---

## 3. Monorepo Folder Structure

```text
JCPL-TalentHub/
├── frontend/                   # Next.js App Router, TypeScript, Tailwind, Shadcn UI
│   ├── src/
│   │   ├── app/                # Route groups: (auth)/login, (protected)/dashboard, departments, etc.
│   │   ├── components/         # Reusable UI primitives, layout shell, domain modules
│   │   ├── lib/                # Typed API client, Supabase browser client, auth context, formatters
│   │   └── types/              # Shared TypeScript API contracts
├── backend/                    # Python FastAPI REST API + Celery workers
│   ├── app/
│   │   ├── api/v1/             # Versioned API routers (auth, dashboard, departments, ...)
│   │   ├── core/               # Config, security/JWT/RBAC, Supabase admin client, rate limiter
│   │   ├── middleware/         # Security headers, request ID, audit context
│   │   ├── schemas/            # Pydantic request/response contracts
│   │   ├── services/           # Business logic & audit service
│   │   ├── integrations/       # Modular adapters (email, whatsapp, naukri, linkedin, ai)
│   │   └── workers/            # Celery app and background task definitions
│   └── tests/                  # Pytest unit, security, and integration tests
├── database/
│   ├── migrations/             # Ordered PostgreSQL SQL migrations + RLS + indexes
│   └── seeds/                  # Development-only fictional manufacturing seed data
├── templates/                  # Offer letter DOCX/HTML, email, and Excel import templates
├── tests/                      # Cross-stack E2E Playwright specs
├── deployment/                 # Nginx/Cloudflare Zero Trust, backup scripts, systemd/k8s notes
├── documentation/              # Architecture, ERD, security checklist, user manual
├── docker-compose.yml          # Local full-stack orchestration (frontend, backend, worker, redis)
├── .env.example                # Documented placeholder environment variables
└── README.md                   # Setup and operational instructions
```
