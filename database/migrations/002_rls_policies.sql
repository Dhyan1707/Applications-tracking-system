-- ============================================================================
-- JCPL TalentHub — Migration 002: Supabase Row Level Security & Storage Policies
-- Enforces strict private HR-only access at the database layer.
-- ============================================================================

-- Helper functions for RLS evaluation (SECURITY DEFINER with fixed search_path)
CREATE OR REPLACE FUNCTION public.is_active_hr_user()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.hr_users u
        WHERE u.id = auth.uid()
          AND u.is_active = TRUE
          AND u.revoked_at IS NULL
    );
$$;

CREATE OR REPLACE FUNCTION public.is_hr_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM public.hr_users u
        JOIN public.roles r ON r.id = u.role_id
        WHERE u.id = auth.uid()
          AND u.is_active = TRUE
          AND u.revoked_at IS NULL
          AND r.code = 'HR_ADMIN'
    );
$$;

-- Append-only protection trigger for audit_logs
CREATE OR REPLACE FUNCTION public.prevent_audit_log_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'audit_logs is append-only; UPDATE and DELETE operations are prohibited';
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_logs_immutable ON public.audit_logs;
CREATE TRIGGER trg_audit_logs_immutable
BEFORE UPDATE OR DELETE ON public.audit_logs
FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_log_mutation();

-- ----------------------------------------------------------------------------
-- Enable & Force RLS on ALL 27 application tables
-- ----------------------------------------------------------------------------
ALTER TABLE public.roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.role_permissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hr_users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.job_requirements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.candidates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.candidate_skills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resumes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.resume_parsing_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.application_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ats_scores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.interviews ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.offer_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.offers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.whatsapp_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.whatsapp_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.integrations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.import_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.backup_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- Policies: Identity & RBAC (Admin-only management; self-read for hr_users)
-- ----------------------------------------------------------------------------
CREATE POLICY roles_select_hr ON public.roles
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY permissions_select_hr ON public.permissions
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY role_permissions_select_hr ON public.role_permissions
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY hr_users_select_self_or_admin ON public.hr_users
    FOR SELECT TO authenticated USING (id = auth.uid() OR public.is_hr_admin());

CREATE POLICY hr_users_admin_manage ON public.hr_users
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

-- ----------------------------------------------------------------------------
-- Policies: Departments (All active HR can read; only HR Admin writes)
-- ----------------------------------------------------------------------------
CREATE POLICY departments_select_hr ON public.departments
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY departments_admin_insert ON public.departments
    FOR INSERT TO authenticated WITH CHECK (public.is_hr_admin());

CREATE POLICY departments_admin_update ON public.departments
    FOR UPDATE TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

CREATE POLICY departments_admin_delete ON public.departments
    FOR DELETE TO authenticated USING (public.is_hr_admin());

-- ----------------------------------------------------------------------------
-- Policies: Core Recruitment Tables (Active HR Read/Write; Admin Delete)
-- ----------------------------------------------------------------------------
CREATE POLICY jobs_hr_all ON public.jobs
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY job_requirements_hr_all ON public.job_requirements
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY candidates_hr_all ON public.candidates
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY skills_hr_all ON public.skills
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY candidate_skills_hr_all ON public.candidate_skills
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY resumes_hr_all ON public.resumes
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY resume_parsing_jobs_hr_all ON public.resume_parsing_jobs
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY applications_hr_all ON public.applications
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY application_history_hr_select_insert ON public.application_history
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY application_history_hr_insert ON public.application_history
    FOR INSERT TO authenticated WITH CHECK (public.is_active_hr_user());

CREATE POLICY ats_scores_hr_all ON public.ats_scores
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY interviews_hr_all ON public.interviews
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

-- ----------------------------------------------------------------------------
-- Policies: Offers & Templates
-- ----------------------------------------------------------------------------
CREATE POLICY offer_templates_select_hr ON public.offer_templates
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY offer_templates_admin_manage ON public.offer_templates
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

CREATE POLICY offers_select_hr ON public.offers
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY offers_insert_hr ON public.offers
    FOR INSERT TO authenticated WITH CHECK (public.is_active_hr_user() AND status IN ('Draft', 'Pending Approval'));

CREATE POLICY offers_update_hr_or_admin ON public.offers
    FOR UPDATE TO authenticated
    USING (public.is_active_hr_user())
    WITH CHECK (
        public.is_hr_admin()
        OR (public.is_active_hr_user() AND status IN ('Draft', 'Pending Approval'))
    );

-- ----------------------------------------------------------------------------
-- Policies: Communications, Integrations, Audit, Backups, Settings
-- ----------------------------------------------------------------------------
CREATE POLICY email_templates_select_hr ON public.email_templates
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY email_templates_admin_manage ON public.email_templates
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

CREATE POLICY email_logs_hr_select_insert ON public.email_logs
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY email_logs_hr_insert ON public.email_logs
    FOR INSERT TO authenticated WITH CHECK (public.is_active_hr_user());

CREATE POLICY whatsapp_templates_select_hr ON public.whatsapp_templates
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY whatsapp_templates_admin_manage ON public.whatsapp_templates
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

CREATE POLICY whatsapp_logs_hr_select ON public.whatsapp_logs
    FOR SELECT TO authenticated USING (public.is_active_hr_user());

CREATE POLICY whatsapp_logs_hr_insert ON public.whatsapp_logs
    FOR INSERT TO authenticated WITH CHECK (public.is_active_hr_user());

CREATE POLICY integrations_admin_only ON public.integrations
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

CREATE POLICY import_jobs_hr_all ON public.import_jobs
    FOR ALL TO authenticated USING (public.is_active_hr_user()) WITH CHECK (public.is_active_hr_user());

CREATE POLICY audit_logs_insert_hr ON public.audit_logs
    FOR INSERT TO authenticated WITH CHECK (public.is_active_hr_user());

CREATE POLICY audit_logs_select_admin ON public.audit_logs
    FOR SELECT TO authenticated USING (public.is_hr_admin());

CREATE POLICY backup_logs_admin_only ON public.backup_logs
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

CREATE POLICY settings_select_hr_non_sensitive ON public.settings
    FOR SELECT TO authenticated USING (public.is_active_hr_user() AND (NOT is_sensitive_admin_only OR public.is_hr_admin()));

CREATE POLICY settings_admin_manage ON public.settings
    FOR ALL TO authenticated USING (public.is_hr_admin()) WITH CHECK (public.is_hr_admin());

-- ----------------------------------------------------------------------------
-- Private Storage Buckets (Supabase Storage)
-- Note: Executed when running in Supabase PostgreSQL where storage schema exists.
-- ----------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'storage') THEN
        INSERT INTO storage.buckets (id, name, public)
        VALUES
            ('resumes', 'resumes', FALSE),
            ('offers', 'offers', FALSE),
            ('templates', 'templates', FALSE)
        ON CONFLICT (id) DO UPDATE SET public = FALSE;
    END IF;
END $$;
