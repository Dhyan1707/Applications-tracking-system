# JCPL TalentHub — Implementation Plan & Phase Checklist

**Project:** JCPL TalentHub — AI-Powered Enterprise Applicant Tracking System  
**Organization:** Jolly Clamps Private Limited (JCPL)  
**Tagline:** Intelligent Recruitment. Simplified.  
**Access Model:** Strictly Private Internal HR Application (Zero Public Access)

---

## 1. Environment Inspection Summary

Initial inspection of `c:\Users\dell\Desktop\ATS` confirmed an empty directory with no pre-existing files or dependencies. Local CLI runtimes (`node`, `npm`, `python`, `docker`, `git`) are not pre-installed in the active PATH on this workstation, so all services are structured for reproducible execution via Docker Compose and standard local virtual environments once runtimes are available.

---

## 2. Feature Readiness & External Dependency Matrix

### A. Immediately Implementable (Phase 1–5 Core & Mocked Adapters)
- **Database & RLS:** Complete PostgreSQL schema (27 normalized tables), indexes, triggers, and Supabase Row Level Security policies.
- **Private Auth & RBAC:** Supabase Auth (invite-only), TOTP MFA enforcement, HR email allowlist, immediate session/account revocation, `HR_ADMIN` and `HR_EXECUTIVE` roles.
- **Application Shell & UI:** Next.js App Router, Tailwind CSS, Shadcn-inspired accessible components, collapsible sidebar, breadcrumbs, `Ctrl+K` global search, light/dark mode.
- **Operational HR Dashboard & Department Management:** Real PostgreSQL queries, quick actions, dynamic department CRUD with safe delete guards.
- **Jobs, Candidates, Applications, Interviews:** Full lifecycle management, status history audit trail, server-side pagination/filtering.
- **Resume Upload & Parsing Pipeline:** Private Supabase Storage signed URLs, SHA-256 duplicate detection, Celery + Redis background workers, PyMuPDF / python-docx / Tesseract OCR / spaCy / RapidFuzz deterministic extraction (non-AI fallback built-in).
- **Explainable ATS Scoring:** Weighted deterministic scoring (40/25/15/10/10 default, customizable per job) with evidence excerpts and protected-attribute exclusion.
- **Duplicate Candidate Detection:** Email, phone, file hash, fuzzy name + company signals with side-by-side manual review/merge.
- **Excel Import/Export:** Pandas + OpenPyXL with column mapping, validation preview, formula-injection sanitization, and audit logging.
- **Offer Letter Generation:** `docxtpl` / ReportLab PDF generation, approval workflow, versioning.
- **Audit Logs & Backup Tracking:** Append-only audit trail and automated PostgreSQL/storage backup orchestration scripts.
- **Mock Communication & Portal Providers:** Sandbox email, mock WhatsApp, and "Not Configured / Awaiting Provider Approval" portal adapters.

### B. Requires Company Credentials, Infrastructure, or IT Approval
| Dependency | Purpose | Required From JCPL IT / Vendors |
|---|---|---|
| **Supabase Project (Prod & Staging)** | PostgreSQL, Auth (MFA), Private Storage | Supabase Org URL, Anon Key, Service Role Key, JWT Secret |
| **Cloudflare Zero Trust / Corporate VPN** | Perimeter access restriction to HR IPs/SSO | Cloudflare Access team domain, policy rules, DNS records |
| **Microsoft Graph API or Gmail API** | Official email delivery & recruitment mailbox sync | Azure AD App Registration (`Mail.Send`, `Mail.Read` scoped) or Google Workspace OAuth |
| **WhatsApp Business Cloud API** | Approved template notifications & webhooks | Meta Business Manager ID, Phone Number ID, Permanent Token, Approved Templates |
| **OpenAI API (Optional AI Enhancement)** | Enhanced structured extraction & explanations | Company Data Processing Addendum (DPA) approval + `OPENAI_API_KEY` |
| **Naukri Enterprise / Partner API** | Direct job-board candidate sync | Official Naukri employer API agreement, client credentials, endpoint docs |
| **LinkedIn Talent Solutions / RSC** | Official ATS application sync | LinkedIn Partner approval, OAuth client ID/secret, API documentation |
| **ClamAV / Malware Scanner** | Production AV scanning on resume uploads | Container/daemon deployment & signature update schedule |
| **Encrypted Off-site Backup Bucket** | Automated encrypted DB & document backups | AWS S3 / Backblaze B2 / Azure Blob credentials + KMS encryption key |

---

## 3. Required Environment Variables

All variables are documented in `.env.example`. Critical separation rules:
- **Public (`NEXT_PUBLIC_*`)**: Only `NEXT_PUBLIC_APP_NAME`, `NEXT_PUBLIC_API_BASE_URL`, `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `NEXT_PUBLIC_APP_ENV`.
- **Server-Only Secrets (Backend / Worker)**: `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_JWT_SECRET`, `DATABASE_URL`, `REDIS_URL`, `SECRET_ENCRYPTION_KEY`, `DEV_BOOTSTRAP_TOKEN` (dev only), `OPENAI_API_KEY` (optional), `EMAIL_PROVIDER_CLIENT_SECRET`, `WHATSAPP_ACCESS_TOKEN`, `WHATSAPP_WEBHOOK_VERIFY_TOKEN`, `NAUKRI_API_KEY`, `LINKEDIN_CLIENT_SECRET`.

---

## 4. Phase-Wise Development Checklist

### Phase 1: Architecture, Database Foundation, Auth, Layout, Dashboard & Departments *(Current Focus)*
- [x] Inspect workspace and document architecture, ERD, and plan
- [x] Scaffold monorepo structure (`frontend/`, `backend/`, `database/`, `templates/`, `tests/`, `deployment/`, `documentation/`)
- [x] Create PostgreSQL schema (`001_initial_schema.sql`), RLS policies (`002_rls_policies.sql`), indexes/triggers (`003_indexes_and_functions.sql`), and dev seed (`001_dev_seed.sql`)
- [x] Implement FastAPI core security: Supabase JWT verification, MFA AAL2 enforcement, HR allowlist check, active-account revocation, RBAC (`HR_ADMIN`, `HR_EXECUTIVE`), append-only audit logging, security headers, rate limiting
- [x] Implement Phase 1 Backend APIs: `/health`, `/auth/me`, `/auth/dev-bootstrap`, `/dashboard/summary`, `/departments/*`
- [x] Implement Next.js App Router foundation: private route middleware, `noindex` headers, Corporate Login with MFA & Forgot Password (no sign-up), Collapsible Sidebar (`MAIN`, `RECRUITMENT`, `COMMUNICATION`, `DATA MANAGEMENT`, `ADMINISTRATION`), Breadcrumbs, `Ctrl+K` Global Search, Light/Dark mode
- [x] Implement Phase 1 Frontend pages: Operational Dashboard & Department Management (CRUD, search, active toggle, associated jobs, delete protection)
- [x] Write Phase 1 Pytest & Playwright test specifications

### Phase 2: Jobs, Candidates, Applications, Private Resume Storage & Duplicate Detection
- [ ] Job Openings CRUD, duplicate/archive/reopen/close, job-specific ATS weights UI & API
- [ ] Candidate Database CRUD, tabbed detail page (Overview, Resume, Applications, ATS Evaluation, Interviews, Communication History, Offer Details, Activity History)
- [ ] Multi-job applications without duplicate candidate profiles + table-based status tracking with mandatory audit history
- [ ] Drag-and-drop Resume Upload (single & bulk up to 100 files), SHA-256 hash check, private Supabase Storage signed URLs, ClamAV hook
- [ ] Side-by-side Duplicate Candidate Detection & Merge workflow

### Phase 3: Background Workers, AI Resume Parsing, Explainable ATS Scoring, Search & Excel
- [ ] Celery + Redis workers for async resume parsing (`PyMuPDF`, `python-docx`, `Tesseract OCR`, `spaCy`, `RapidFuzz`, optional OpenAI with prompt-injection isolation & deterministic fallback)
- [ ] HR Verification Queue for extracted resume fields with confidence indicators & excerpts
- [ ] Explainable ATS Scoring engine (40/25/15/10/10 weights, score categories, missing vs unverified distinction)
- [ ] Fast server-side multi-filter search, saved filter preferences, column visibility, bulk status updates
- [ ] Excel Import (mapping, validation, duplicate preview) & Export (selected/filtered, formula-injection safe, audited)

### Phase 4: Interview Scheduling, Email Notifications, Mailbox Resume Import & Offer Letters
- [ ] Interview scheduling (calendar & list views, reschedule/cancel, reminders)
- [ ] Email template engine, Microsoft Graph / Gmail provider abstraction, sandbox mock default, delivery logs & retries
- [ ] OAuth recruitment mailbox sync for automatic resume ingestion
- [ ] Offer letter generation (`docxtpl` + ReportLab PDF), HR Admin approval gate, versioning, and delivery

### Phase 5: WhatsApp, Portal Adapters, Audit Logs & Backup Management
- [ ] WhatsApp Business Cloud API adapter (opt-in verification, template preview, webhook signature verification, mock default)
- [ ] Modular Naukri & LinkedIn adapters (honest `Not Configured` / `Awaiting Provider Approval` states, no scraping)
- [ ] Audit Log viewer (append-only, sanitized) & Settings/Integrations/HR User Management UI
- [ ] Automated encrypted PostgreSQL + Storage backup orchestration & restore verification runbook

### Phase 6: Security Hardening, Performance Verification, Deployment & Handover
- [ ] OWASP security audit, RLS bypass negative tests, CSP & CORS verification
- [ ] Load/performance testing against 10,000 candidate records & 100-resume batches
- [ ] Production Docker/Cloudflare Zero Trust deployment configuration
- [ ] Final HR User Manual, Security Checklist, Backup/Recovery Guide, and Integration Guide
