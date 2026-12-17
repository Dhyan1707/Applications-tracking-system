# JCPL TalentHub — Database Architecture & ER Diagram

## 1. Entity-Relationship Diagram

```mermaid
erDiagram
    roles ||--o{ role_permissions : grants
    permissions ||--o{ role_permissions : mapped_to
    roles ||--o{ hr_users : assigned_to

    hr_users ||--o{ jobs : assigned_hr
    hr_users ||--o{ candidates : assigned_hr
    hr_users ||--o{ audit_logs : actor

    departments ||--o{ jobs : owns
    jobs ||--o{ job_requirements : defines
    jobs ||--o{ applications : receives
    jobs ||--o{ offers : generates

    candidates ||--o{ applications : submits
    candidates ||--o{ resumes : owns
    candidates ||--o{ candidate_skills : possesses
    skills ||--o{ candidate_skills : cataloged_in

    resumes ||--o{ resume_parsing_jobs : queued_for
    applications ||--o{ ats_scores : evaluated_by
    applications ||--o{ interviews : schedules
    applications ||--o{ offers : receives
    applications ||--o{ application_history : tracks

    offer_templates ||--o{ offers : formats
    email_templates ||--o{ email_logs : renders
    whatsapp_templates ||--o{ whatsapp_logs : renders
    candidates ||--o{ email_logs : receives
    candidates ||--o{ whatsapp_logs : receives
```

---

## 2. Normalized Tables Overview (27 Core Tables)

| Domain | Tables | Key Constraints & Security Notes |
|---|---|---|
| **Identity & RBAC** | `roles`, `permissions`, `role_permissions`, `hr_users` | `hr_users.id` links to `auth.users(id)`. `email` is unique & allowlisted. `is_active` + `revoked_at` enforce instant revocation. |
| **Organization & Jobs** | `departments`, `jobs`, `job_requirements` | `departments.code` unique. Deletion of departments with jobs blocked by `ON DELETE RESTRICT` + service check. `jobs.job_code` auto-generated (`JCPL-JOB-YYYY-NNNN`). `ats_weights` JSONB validated to sum to 100. |
| **Candidates & Resumes** | `candidates`, `resumes`, `resume_parsing_jobs`, `skills`, `candidate_skills` | `candidates.candidate_code` auto-generated (`JCPL-CAN-NNNNNN`). Normalized email/mobile indexes for duplicate detection. `resumes.file_hash_sha256` detects exact duplicate files. |
| **Applications & ATS** | `applications`, `ats_scores`, `application_history` | Unique `(candidate_id, job_id)` prevents duplicate applications per job while allowing one candidate across multiple jobs. `ats_scores` stored per application, never as a global candidate score. |
| **Interviews & Offers** | `interviews`, `offer_templates`, `offers` | `offers.offer_code` auto-generated. Status enforces HR Admin approval before release. |
| **Communications** | `email_templates`, `email_logs`, `whatsapp_templates`, `whatsapp_logs` | Tracks provider message ID, idempotency key, opt-in status, and retry count. |
| **Operations & Governance** | `integrations`, `import_jobs`, `audit_logs`, `backup_logs`, `settings` | `integrations` stores non-secret config only (secrets in env/secret manager). `audit_logs` is append-only (UPDATE/DELETE blocked by trigger). |

---

## 3. Row Level Security (RLS) Policy Matrix

All 27 tables have `ENABLE ROW LEVEL SECURITY` and `FORCE ROW LEVEL SECURITY`:

- **General HR Read/Write (`HR_ADMIN` & active `HR_EXECUTIVE`)**:
  - `departments`: Read by active HR; Write by `HR_ADMIN` only.
  - `jobs`, `job_requirements`, `candidates`, `applications`, `resumes`, `resume_parsing_jobs`, `skills`, `candidate_skills`, `ats_scores`, `interviews`, `application_history`, `import_jobs`, `email_logs`, `whatsapp_logs`: Read/Write by active HR users (`is_active_hr_user()`).
  - `offers`: Read/Draft by active HR; Approval/Release restricted to `HR_ADMIN` (enforced via backend & RLS policy).
  - `offer_templates`, `email_templates`, `whatsapp_templates`: Read by active HR; Write by `HR_ADMIN`.
  - `hr_users`, `roles`, `permissions`, `role_permissions`, `integrations`, `backup_logs`, `settings`: Read/Write restricted to `HR_ADMIN` (except `hr_users` self-read of own profile).
  - `audit_logs`: `INSERT` allowed for active HR / service role; `SELECT` restricted to `HR_ADMIN`; `UPDATE`/`DELETE` denied unconditionally via trigger.

---

## 4. Storage Security (`supabase.storage`)

- Bucket `resumes` (`public = false`, max size configurable, allowed MIME: `application/pdf`, `application/vnd.openxmlformats-officedocument.wordprocessingml.document`).
- Bucket `offers` (`public = false`, allowed MIME: `application/pdf`, `application/vnd.openxmlformats-officedocument.wordprocessingml.document`).
- Bucket `templates` (`public = false`).
- RLS on `storage.objects` denies all `anon` and non-HR access; active HR access uses backend-minted short-lived signed URLs (60–300 seconds) with audit logging.
