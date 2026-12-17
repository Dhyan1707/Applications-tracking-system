-- ============================================================================
-- JCPL TalentHub — Migration 003: Indexes, Triggers, Code Generators & RBAC Catalog
-- ============================================================================

-- Generic updated_at trigger
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;

-- Apply updated_at trigger to relevant tables
DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOREACH tbl IN ARRAY ARRAY[
        'roles', 'hr_users', 'departments', 'jobs', 'candidates',
        'resume_parsing_jobs', 'applications', 'interviews',
        'offer_templates', 'offers', 'email_templates',
        'whatsapp_templates', 'integrations', 'settings'
    ]
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS trg_%I_updated_at ON public.%I;', tbl, tbl);
        EXECUTE format('CREATE TRIGGER trg_%I_updated_at BEFORE UPDATE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();', tbl, tbl);
    END LOOP;
END $$;

-- Sequences for human-readable enterprise IDs
CREATE SEQUENCE IF NOT EXISTS public.job_code_seq START 1001;
CREATE SEQUENCE IF NOT EXISTS public.candidate_code_seq START 10001;
CREATE SEQUENCE IF NOT EXISTS public.offer_code_seq START 1001;

-- Performance Indexes for 10,000+ candidates & 100-resume batches
CREATE INDEX IF NOT EXISTS idx_hr_users_email_active ON public.hr_users (email, is_active);
CREATE INDEX IF NOT EXISTS idx_departments_active_name ON public.departments (is_active, name);
CREATE INDEX IF NOT EXISTS idx_jobs_status_dept ON public.jobs (status, department_id) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_jobs_assigned_hr ON public.jobs (assigned_hr_id) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_candidates_norm_email ON public.candidates (normalized_email) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_candidates_norm_mobile ON public.candidates (normalized_mobile) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_candidates_name_trgm ON public.candidates USING GIN (full_name gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_candidates_location ON public.candidates (current_location) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_candidates_source ON public.candidates (source) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_resumes_hash ON public.resumes (file_hash_sha256) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_resumes_candidate ON public.resumes (candidate_id) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_applications_job_status ON public.applications (job_id, status) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_applications_candidate ON public.applications (candidate_id) WHERE deleted_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_ats_scores_app_eval ON public.ats_scores (application_id, evaluated_at DESC);
CREATE INDEX IF NOT EXISTS idx_interviews_date_status ON public.interviews (interview_date, status);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON public.audit_logs (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON public.audit_logs (entity_type, entity_id);

-- ----------------------------------------------------------------------------
-- Seed Base Roles & Permissions Catalog (Idempotent)
-- ----------------------------------------------------------------------------
INSERT INTO public.roles (code, name, description)
VALUES
    ('HR_ADMIN', 'HR Administrator', 'Full administrative control over HR users, departments, integrations, offer approvals, audit logs, backups, and settings.'),
    ('HR_EXECUTIVE', 'HR Executive', 'Operational recruitment access for jobs, candidates, resume processing, ATS review, interviews, and authorized communications.')
ON CONFLICT (code) DO NOTHING;

INSERT INTO public.permissions (code, module, description) VALUES
    ('dashboard.view', 'dashboard', 'View operational HR dashboard'),
    ('departments.view', 'departments', 'View departments and associated jobs'),
    ('departments.manage', 'departments', 'Create, edit, activate/deactivate, and delete unused departments'),
    ('jobs.manage', 'jobs', 'Create, edit, duplicate, archive, reopen, and close job openings'),
    ('candidates.manage', 'candidates', 'Create, edit, and search candidate profiles'),
    ('candidates.merge', 'candidates', 'Merge duplicate candidate records'),
    ('resumes.upload', 'resumes', 'Upload and verify parsed resumes'),
    ('applications.manage', 'applications', 'Update application statuses and review ATS evaluations'),
    ('interviews.manage', 'interviews', 'Schedule, reschedule, and cancel interviews'),
    ('offers.draft', 'offers', 'Create and preview draft offer letters'),
    ('offers.approve', 'offers', 'Approve and release official offer letters'),
    ('communications.send', 'communications', 'Send authorized emails and WhatsApp template messages'),
    ('templates.manage', 'communications', 'Manage email, WhatsApp, and offer letter templates'),
    ('excel.import_export', 'data', 'Import and export authorized candidate data'),
    ('integrations.manage', 'admin', 'Configure external integration settings'),
    ('users.manage', 'admin', 'Invite, update, and revoke HR user accounts'),
    ('audit.view', 'admin', 'View append-only activity and audit logs'),
    ('backups.manage', 'admin', 'Trigger and monitor encrypted database and document backups'),
    ('settings.manage', 'admin', 'Configure system-wide settings and security policies')
ON CONFLICT (code) DO NOTHING;

-- Map permissions to HR_ADMIN (all permissions)
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM public.roles r
CROSS JOIN public.permissions p
WHERE r.code = 'HR_ADMIN'
ON CONFLICT DO NOTHING;

-- Map operational permissions to HR_EXECUTIVE
INSERT INTO public.role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM public.roles r
JOIN public.permissions p ON p.code IN (
    'dashboard.view',
    'departments.view',
    'jobs.manage',
    'candidates.manage',
    'candidates.merge',
    'resumes.upload',
    'applications.manage',
    'interviews.manage',
    'offers.draft',
    'communications.send',
    'excel.import_export'
)
WHERE r.code = 'HR_EXECUTIVE'
ON CONFLICT DO NOTHING;
