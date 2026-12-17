-- ============================================================================
-- JCPL TalentHub — Migration 001: Initial Normalized PostgreSQL Schema
-- Organization: Jolly Clamps Private Limited (JCPL)
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- ----------------------------------------------------------------------------
-- 1. RBAC: roles, permissions, role_permissions, hr_users
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.roles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE CHECK (code IN ('HR_ADMIN', 'HR_EXECUTIVE')),
    name TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.permissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE,
    module TEXT NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.role_permissions (
    role_id UUID NOT NULL REFERENCES public.roles(id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES public.permissions(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (role_id, permission_id)
);

CREATE TABLE IF NOT EXISTS public.hr_users (
    id UUID PRIMARY KEY, -- Matches Supabase auth.users(id)
    email TEXT NOT NULL UNIQUE,
    full_name TEXT NOT NULL,
    employee_code TEXT UNIQUE,
    role_id UUID NOT NULL REFERENCES public.roles(id) ON DELETE RESTRICT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    mfa_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    invited_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    last_login_at TIMESTAMPTZ,
    revoked_at TIMESTAMPTZ,
    revoked_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT hr_users_email_lowercase CHECK (email = LOWER(email))
);

-- ----------------------------------------------------------------------------
-- 2. Departments (Dynamic, HR-managed)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.departments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL UNIQUE,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT departments_code_format CHECK (code ~ '^[A-Z0-9_-]{2,20}$')
);

-- ----------------------------------------------------------------------------
-- 3. Jobs & Job Requirements
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    job_code TEXT NOT NULL UNIQUE,
    title TEXT NOT NULL,
    department_id UUID NOT NULL REFERENCES public.departments(id) ON DELETE RESTRICT,
    designation TEXT NOT NULL,
    description TEXT NOT NULL,
    vacancies INTEGER NOT NULL DEFAULT 1 CHECK (vacancies > 0),
    employment_type TEXT NOT NULL CHECK (employment_type IN ('Full-Time', 'Contract', 'Apprentice', 'Internship', 'Consultant')),
    work_location TEXT NOT NULL,
    min_qualification TEXT,
    preferred_qualification TEXT,
    min_experience_years NUMERIC(4,1) NOT NULL DEFAULT 0 CHECK (min_experience_years >= 0),
    max_experience_years NUMERIC(4,1) CHECK (max_experience_years IS NULL OR max_experience_years >= min_experience_years),
    required_skills JSONB NOT NULL DEFAULT '[]'::jsonb,
    preferred_skills JSONB NOT NULL DEFAULT '[]'::jsonb,
    relevant_industry_experience TEXT,
    salary_min_lpa NUMERIC(10,2),
    salary_max_lpa NUMERIC(10,2),
    salary_currency TEXT NOT NULL DEFAULT 'INR',
    notice_period_preference TEXT,
    closing_date DATE,
    assigned_hr_id UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'Draft' CHECK (status IN ('Draft', 'Open', 'On Hold', 'Closed', 'Cancelled')),
    ats_weights JSONB NOT NULL DEFAULT '{"technical_skills":40,"relevant_experience":25,"qualification":15,"industry_experience":10,"other_requirements":10}'::jsonb,
    is_archived BOOLEAN NOT NULL DEFAULT FALSE,
    deleted_at TIMESTAMPTZ,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT jobs_salary_range_valid CHECK (salary_max_lpa IS NULL OR salary_min_lpa IS NULL OR salary_max_lpa >= salary_min_lpa)
);

CREATE TABLE IF NOT EXISTS public.job_requirements (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    job_id UUID NOT NULL REFERENCES public.jobs(id) ON DELETE CASCADE,
    category TEXT NOT NULL CHECK (category IN ('technical_skill', 'qualification', 'experience', 'industry', 'certification', 'other')),
    requirement_text TEXT NOT NULL,
    is_mandatory BOOLEAN NOT NULL DEFAULT TRUE,
    weight_override NUMERIC(5,2),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 4. Candidates, Skills, Resumes & Resume Parsing Jobs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.candidates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_code TEXT NOT NULL UNIQUE,
    full_name TEXT NOT NULL,
    email TEXT,
    normalized_email TEXT,
    mobile_number TEXT,
    normalized_mobile TEXT,
    current_location TEXT,
    preferred_location TEXT,
    qualification TEXT,
    specialization TEXT,
    college_university TEXT,
    passing_year INTEGER CHECK (passing_year IS NULL OR (passing_year >= 1950 AND passing_year <= 2100)),
    current_company TEXT,
    current_designation TEXT,
    total_experience_years NUMERIC(4,1) CHECK (total_experience_years IS NULL OR total_experience_years >= 0),
    relevant_experience_years NUMERIC(4,1) CHECK (relevant_experience_years IS NULL OR relevant_experience_years >= 0),
    industry_experience TEXT,
    certifications JSONB NOT NULL DEFAULT '[]'::jsonb,
    current_ctc_lpa NUMERIC(10,2),
    expected_ctc_lpa NUMERIC(10,2),
    notice_period_days INTEGER CHECK (notice_period_days IS NULL OR notice_period_days >= 0),
    source TEXT NOT NULL DEFAULT 'Manual Entry' CHECK (source IN ('Naukri', 'LinkedIn', 'Email', 'Employee Referral', 'Walk-in', 'Consultancy', 'Manual Entry', 'Other')),
    assigned_hr_id UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    internal_remarks TEXT,
    whatsapp_opt_in BOOLEAN NOT NULL DEFAULT FALSE,
    whatsapp_opt_out_at TIMESTAMPTZ,
    consent_recorded_at TIMESTAMPTZ,
    merged_into_candidate_id UUID REFERENCES public.candidates(id) ON DELETE SET NULL,
    is_archived BOOLEAN NOT NULL DEFAULT FALSE,
    deleted_at TIMESTAMPTZ,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.skills (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    normalized_name TEXT NOT NULL UNIQUE,
    category TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.candidate_skills (
    candidate_id UUID NOT NULL REFERENCES public.candidates(id) ON DELETE CASCADE,
    skill_id UUID NOT NULL REFERENCES public.skills(id) ON DELETE CASCADE,
    proficiency TEXT,
    years_used NUMERIC(4,1),
    source TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual', 'parsed', 'verified')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (candidate_id, skill_id)
);

CREATE TABLE IF NOT EXISTS public.resumes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_id UUID REFERENCES public.candidates(id) ON DELETE SET NULL,
    file_name TEXT NOT NULL,
    storage_bucket TEXT NOT NULL DEFAULT 'resumes',
    storage_path TEXT NOT NULL UNIQUE,
    mime_type TEXT NOT NULL,
    file_size_bytes BIGINT NOT NULL CHECK (file_size_bytes > 0),
    file_hash_sha256 TEXT NOT NULL,
    malware_scan_status TEXT NOT NULL DEFAULT 'pending' CHECK (malware_scan_status IN ('pending', 'clean', 'infected', 'scan_unavailable', 'error')),
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    upload_batch_id UUID,
    uploaded_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.resume_parsing_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    resume_id UUID NOT NULL REFERENCES public.resumes(id) ON DELETE CASCADE,
    target_job_id UUID REFERENCES public.jobs(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'processing', 'awaiting_verification', 'verified', 'failed', 'cancelled')),
    extraction_method TEXT CHECK (extraction_method IN ('pymupdf', 'python_docx', 'tesseract_ocr', 'hybrid', 'fallback')),
    used_ocr BOOLEAN NOT NULL DEFAULT FALSE,
    ai_assisted BOOLEAN NOT NULL DEFAULT FALSE,
    extracted_payload JSONB NOT NULL DEFAULT '{}'::jsonb,
    confidence_scores JSONB NOT NULL DEFAULT '{}'::jsonb,
    missing_fields JSONB NOT NULL DEFAULT '[]'::jsonb,
    potential_duplicate_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
    error_message TEXT,
    verified_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    verified_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 5. Applications, Application History & ATS Scores
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.applications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_id UUID NOT NULL REFERENCES public.candidates(id) ON DELETE RESTRICT,
    job_id UUID NOT NULL REFERENCES public.jobs(id) ON DELETE RESTRICT,
    resume_id UUID REFERENCES public.resumes(id) ON DELETE SET NULL,
    status TEXT NOT NULL DEFAULT 'Applied' CHECK (
        status IN (
            'Applied', 'Under Screening', 'Shortlisted', 'Interview Scheduled',
            'Interview Completed', 'On Hold', 'Selected', 'Rejected',
            'Offer Released', 'Offer Accepted', 'Offer Declined', 'Withdrawn'
        )
    ),
    source TEXT NOT NULL DEFAULT 'Manual Entry',
    assigned_hr_id UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    remarks TEXT,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    deleted_at TIMESTAMPTZ,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT applications_unique_candidate_job UNIQUE (candidate_id, job_id)
);

CREATE TABLE IF NOT EXISTS public.application_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES public.applications(id) ON DELETE CASCADE,
    previous_status TEXT,
    new_status TEXT NOT NULL,
    changed_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    remarks TEXT,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.ats_scores (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES public.applications(id) ON DELETE CASCADE,
    overall_score NUMERIC(5,2) NOT NULL CHECK (overall_score >= 0 AND overall_score <= 100),
    score_category TEXT NOT NULL CHECK (score_category IN ('Strong Match', 'Potential Match', 'Partial Match', 'Low Match')),
    skills_score NUMERIC(5,2) NOT NULL DEFAULT 0,
    experience_score NUMERIC(5,2) NOT NULL DEFAULT 0,
    qualification_score NUMERIC(5,2) NOT NULL DEFAULT 0,
    industry_score NUMERIC(5,2) NOT NULL DEFAULT 0,
    other_score NUMERIC(5,2) NOT NULL DEFAULT 0,
    weights_snapshot JSONB NOT NULL,
    matched_requirements JSONB NOT NULL DEFAULT '[]'::jsonb,
    missing_requirements JSONB NOT NULL DEFAULT '[]'::jsonb,
    unverified_requirements JSONB NOT NULL DEFAULT '[]'::jsonb,
    component_explanations JSONB NOT NULL DEFAULT '{}'::jsonb,
    resume_evidence JSONB NOT NULL DEFAULT '[]'::jsonb,
    evaluation_version TEXT NOT NULL DEFAULT 'v1.0-deterministic',
    evaluated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 6. Interviews
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.interviews (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    application_id UUID NOT NULL REFERENCES public.applications(id) ON DELETE CASCADE,
    round_name TEXT NOT NULL,
    interview_date DATE NOT NULL,
    interview_time TIME NOT NULL,
    duration_minutes INTEGER NOT NULL DEFAULT 45 CHECK (duration_minutes > 0),
    interviewer_name TEXT NOT NULL,
    interview_mode TEXT NOT NULL CHECK (interview_mode IN ('In-Person', 'Online', 'Telephonic')),
    office_location TEXT,
    meeting_link TEXT,
    instructions TEXT,
    status TEXT NOT NULL DEFAULT 'Scheduled' CHECK (status IN ('Scheduled', 'Rescheduled', 'Completed', 'Cancelled', 'No Show')),
    reminder_sent_at TIMESTAMPTZ,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 7. Offer Templates & Offers
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.offer_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name TEXT NOT NULL UNIQUE,
    description TEXT,
    storage_path TEXT,
    body_html TEXT,
    variables_schema JSONB NOT NULL DEFAULT '[]'::jsonb,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.offers (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    offer_code TEXT NOT NULL UNIQUE,
    application_id UUID NOT NULL REFERENCES public.applications(id) ON DELETE RESTRICT,
    template_id UUID REFERENCES public.offer_templates(id) ON DELETE SET NULL,
    version_number INTEGER NOT NULL DEFAULT 1,
    candidate_name TEXT NOT NULL,
    designation TEXT NOT NULL,
    department_name TEXT NOT NULL,
    work_location TEXT NOT NULL,
    compensation_summary JSONB NOT NULL DEFAULT '{}'::jsonb,
    annual_ctc_inr NUMERIC(12,2) NOT NULL CHECK (annual_ctc_inr >= 0),
    proposed_joining_date DATE NOT NULL,
    probation_months INTEGER NOT NULL DEFAULT 6 CHECK (probation_months >= 0),
    reporting_manager TEXT,
    employment_terms TEXT,
    authorized_signatory TEXT NOT NULL,
    offer_expiry_date DATE NOT NULL,
    status TEXT NOT NULL DEFAULT 'Draft' CHECK (status IN ('Draft', 'Pending Approval', 'Approved', 'Released', 'Accepted', 'Declined', 'Expired', 'Withdrawn')),
    pdf_storage_path TEXT,
    approved_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    approved_at TIMESTAMPTZ,
    released_at TIMESTAMPTZ,
    responded_at TIMESTAMPTZ,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 8. Communications: Email & WhatsApp Templates + Logs
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.email_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    event_type TEXT NOT NULL,
    subject_template TEXT NOT NULL,
    body_template TEXT NOT NULL,
    requires_approval BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.email_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_id UUID REFERENCES public.candidates(id) ON DELETE SET NULL,
    application_id UUID REFERENCES public.applications(id) ON DELETE SET NULL,
    template_id UUID REFERENCES public.email_templates(id) ON DELETE SET NULL,
    recipient_email TEXT NOT NULL,
    subject TEXT NOT NULL,
    provider TEXT NOT NULL CHECK (provider IN ('mock', 'ms_graph', 'gmail')),
    provider_message_id TEXT,
    idempotency_key TEXT UNIQUE,
    status TEXT NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'failed', 'sandbox_logged', 'pending_approval')),
    retry_count INTEGER NOT NULL DEFAULT 0,
    error_message TEXT,
    sent_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    sent_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.whatsapp_templates (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code TEXT NOT NULL UNIQUE,
    meta_template_name TEXT NOT NULL,
    language_code TEXT NOT NULL DEFAULT 'en',
    body_preview TEXT NOT NULL,
    variables_schema JSONB NOT NULL DEFAULT '[]'::jsonb,
    is_approved_by_meta BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.whatsapp_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    candidate_id UUID REFERENCES public.candidates(id) ON DELETE SET NULL,
    application_id UUID REFERENCES public.applications(id) ON DELETE SET NULL,
    template_id UUID REFERENCES public.whatsapp_templates(id) ON DELETE SET NULL,
    recipient_phone TEXT NOT NULL,
    provider TEXT NOT NULL CHECK (provider IN ('mock', 'whatsapp_cloud')),
    provider_message_id TEXT,
    idempotency_key TEXT UNIQUE,
    status TEXT NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'delivered', 'read', 'failed', 'sandbox_logged', 'blocked_no_optin')),
    retry_count INTEGER NOT NULL DEFAULT 0,
    error_message TEXT,
    sent_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    sent_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ----------------------------------------------------------------------------
-- 9. Integrations, Import Jobs, Audit Logs, Backups, Settings
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.integrations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    provider_key TEXT NOT NULL UNIQUE CHECK (provider_key IN ('email_smtp_oauth', 'recruitment_mailbox', 'whatsapp_cloud', 'naukri', 'linkedin', 'openai', 'clamav')),
    display_name TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'not_configured' CHECK (status IN ('not_configured', 'awaiting_provider_approval', 'mock_sandbox', 'connected', 'error', 'disabled')),
    non_secret_config JSONB NOT NULL DEFAULT '{}'::jsonb, -- NEVER store API keys, tokens, or passwords here
    last_sync_at TIMESTAMPTZ,
    last_error TEXT,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.import_jobs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    import_type TEXT NOT NULL CHECK (import_type IN ('excel_candidates', 'bulk_resumes', 'mailbox_resumes', 'naukri_sync', 'linkedin_sync')),
    file_name TEXT,
    total_records INTEGER NOT NULL DEFAULT 0,
    processed_records INTEGER NOT NULL DEFAULT 0,
    success_count INTEGER NOT NULL DEFAULT 0,
    duplicate_count INTEGER NOT NULL DEFAULT 0,
    failed_count INTEGER NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'processing', 'completed', 'completed_with_errors', 'failed', 'cancelled')),
    error_report JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.audit_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    actor_email TEXT,
    action TEXT NOT NULL,
    entity_type TEXT NOT NULL,
    entity_id TEXT,
    summary TEXT NOT NULL,
    changes_sanitized JSONB NOT NULL DEFAULT '{}'::jsonb, -- NEVER store passwords, tokens, keys, or raw resume text
    ip_address TEXT,
    user_agent TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.backup_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    backup_scope TEXT NOT NULL CHECK (backup_scope IN ('postgres_db', 'storage_resumes', 'storage_offers', 'full_system')),
    backup_type TEXT NOT NULL CHECK (backup_type IN ('scheduled', 'manual', 'restore_drill')),
    storage_location TEXT NOT NULL,
    encrypted BOOLEAN NOT NULL DEFAULT TRUE,
    size_bytes BIGINT,
    checksum_sha256 TEXT,
    status TEXT NOT NULL CHECK (status IN ('running', 'success', 'failed')),
    retention_days INTEGER NOT NULL DEFAULT 30,
    error_message TEXT,
    triggered_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    started_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS public.settings (
    key TEXT PRIMARY KEY,
    value JSONB NOT NULL,
    description TEXT,
    is_sensitive_admin_only BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by UUID REFERENCES public.hr_users(id) ON DELETE SET NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
