-- ============================================================================
-- JCPL TalentHub — Development-Only Fictional Seed Data
-- WARNING: NEVER run this seed script in production!
-- All names, emails, phones, and salaries are fictional manufacturing dummies.
-- ============================================================================

-- 1. Sample Manufacturing Departments (editable/deletable by HR Admin)
INSERT INTO public.departments (code, name, description, is_active) VALUES
    ('PROD', 'Production', 'High-volume precision clamp stamping, forming, and assembly lines.', TRUE),
    ('QUAL', 'Quality', 'ISO/IATF quality assurance, metrology lab, and incoming inspection.', TRUE),
    ('SOURC', 'Strategic Sourcing', 'Vendor development, stainless steel raw material procurement, and cost engineering.', TRUE),
    ('PURCH', 'Purchase', 'Operational purchasing, MRP scheduling, and indirect material procurement.', TRUE),
    ('HR', 'Human Resources', 'Talent acquisition, industrial relations, training, and statutory compliance.', TRUE),
    ('FIN', 'Finance', 'Cost accounting, GST compliance, treasury, and plant controlling.', TRUE),
    ('IT', 'IT', 'Enterprise ERP, shop-floor MES infrastructure, and cybersecurity.', TRUE),
    ('MAINT', 'Maintenance', 'Preventive maintenance for CNC, hydraulic presses, and toolroom equipment.', TRUE),
    ('ENG', 'Engineering', 'Product design, CAD/CAM tooling, and process engineering for hose clamps.', TRUE),
    ('LOG', 'Logistics', 'Finished goods warehousing, export dispatch, and domestic freight.', TRUE)
ON CONFLICT (code) DO NOTHING;

-- 2. Initial Integration Status Records (Non-secret metadata only)
INSERT INTO public.integrations (provider_key, display_name, status, non_secret_config) VALUES
    ('email_smtp_oauth', 'Corporate Email Delivery (MS Graph / Gmail)', 'mock_sandbox', '{"mode": "mock", "note": "Development sandbox enabled. Real emails blocked."}'::jsonb),
    ('recruitment_mailbox', 'Recruitment Mailbox Auto-Import', 'not_configured', '{"monitored_folder": "Recruitment/Resumes"}'::jsonb),
    ('whatsapp_cloud', 'WhatsApp Business Cloud API', 'mock_sandbox', '{"mode": "mock", "note": "Mock provider active until Meta credentials approved."}'::jsonb),
    ('naukri', 'Naukri Recruiter Integration', 'awaiting_provider_approval', '{"note": "Awaiting official Naukri enterprise API partner credentials."}'::jsonb),
    ('linkedin', 'LinkedIn Talent Solutions', 'awaiting_provider_approval', '{"note": "Awaiting official LinkedIn RSC partner documentation."}'::jsonb),
    ('openai', 'Optional AI Resume Enhancement', 'disabled', '{"note": "Disabled by default. Requires company DPA approval."}'::jsonb),
    ('clamav', 'Resume Malware Scanner', 'not_configured', '{"note": "Requires ClamAV daemon in deployment."}'::jsonb)
ON CONFLICT (provider_key) DO NOTHING;

-- 3. Default System Settings
INSERT INTO public.settings (key, value, description, is_sensitive_admin_only) VALUES
    ('company_profile', '{"name": "Jolly Clamps Private Limited", "tagline": "Intelligent Recruitment. Simplified.", "branding_primary": "#0F294A"}'::jsonb, 'Company branding configuration', FALSE),
    ('upload_limits', '{"max_file_size_mb": 10, "max_bulk_batch": 100, "allowed_extensions": [".pdf", ".docx"]}'::jsonb, 'Resume upload limits', FALSE),
    ('security_policy', '{"session_timeout_minutes": 60, "require_mfa": true, "allowed_email_domains": ["jollyclamps.com"]}'::jsonb, 'Enterprise access policy', TRUE),
    ('backup_policy', '{"retention_days": 30, "schedule_cron": "0 2 * * *", "encrypt_backups": true}'::jsonb, 'Backup schedule and retention', TRUE)
ON CONFLICT (key) DO NOTHING;

-- 4. Sample Fictional Job Openings (Manufacturing Industry)
INSERT INTO public.jobs (
    job_code, title, department_id, designation, description, vacancies,
    employment_type, work_location, min_qualification, min_experience_years,
    max_experience_years, required_skills, relevant_industry_experience,
    salary_min_lpa, salary_max_lpa, notice_period_preference, status
)
SELECT
    'JCPL-JOB-2026-1001',
    'CNC Turning & VMC Setter',
    d.id,
    'Senior CNC Setter',
    'Setup, offset calibration, and first-article inspection for high-precision automotive clamp tooling components.',
    2,
    'Full-Time',
    'Pune Plant - Chakan MIDC',
    'Diploma in Mechanical Engineering / ITI Machinist',
    3.0,
    7.0,
    '["CNC Turning", "Fanuc Control", "GD&T", "Micrometer & Vernier", "Tool Offset"]'::jsonb,
    'Automotive Components / Precision Machining',
    4.20,
    6.50,
    '30 Days',
    'Open'
FROM public.departments d WHERE d.code = 'PROD'
ON CONFLICT (job_code) DO NOTHING;

INSERT INTO public.jobs (
    job_code, title, department_id, designation, description, vacancies,
    employment_type, work_location, min_qualification, min_experience_years,
    max_experience_years, required_skills, relevant_industry_experience,
    salary_min_lpa, salary_max_lpa, notice_period_preference, status
)
SELECT
    'JCPL-JOB-2026-1002',
    'Quality Assurance Engineer (IATF 16949)',
    d.id,
    'QA Engineer',
    'Manage PPAP documentation, SPC charting, salt-spray corrosion test audits, and customer 8D CAPA closures.',
    1,
    'Full-Time',
    'Pune Plant - Chakan MIDC',
    'B.E. / B.Tech in Mechanical or Production Engineering',
    2.5,
    5.5,
    '["IATF 16949", "PPAP", "8D CAPA", "SPC", "FMEA", "Minitab"]'::jsonb,
    'Sheet Metal / Fasteners / Auto Ancillary',
    5.50,
    8.00,
    '30-45 Days',
    'Open'
FROM public.departments d WHERE d.code = 'QUAL'
ON CONFLICT (job_code) DO NOTHING;

INSERT INTO public.jobs (
    job_code, title, department_id, designation, description, vacancies,
    employment_type, work_location, min_qualification, min_experience_years,
    max_experience_years, required_skills, relevant_industry_experience,
    salary_min_lpa, salary_max_lpa, notice_period_preference, status
)
SELECT
    'JCPL-JOB-2026-1003',
    'Assistant Manager - Strategic Sourcing',
    d.id,
    'Assistant Manager',
    'Lead stainless steel strip (SS 304/316) vendor negotiation, VA/VE cost reduction, and supplier quality audits.',
    1,
    'Full-Time',
    'Mumbai Corporate Office',
    'B.E. Mechanical + MBA Operations / Supply Chain',
    4.0,
    8.0,
    '["Strategic Sourcing", "Stainless Steel Procurement", "Vendor Development", "SAP MM", "Should Costing"]'::jsonb,
    'Automotive / Industrial Hardware Manufacturing',
    8.50,
    12.00,
    '60 Days',
    'Open'
FROM public.departments d WHERE d.code = 'SOURC'
ON CONFLICT (job_code) DO NOTHING;

-- 5. Sample Fictional Candidates (Strictly Dummy Data — No Real PII)
INSERT INTO public.candidates (
    candidate_code, full_name, email, normalized_email, mobile_number, normalized_mobile,
    current_location, preferred_location, qualification, specialization,
    current_company, current_designation, total_experience_years, relevant_experience_years,
    industry_experience, current_ctc_lpa, expected_ctc_lpa, notice_period_days, source
) VALUES
    (
        'JCPL-CAN-010001', 'Aarav Deshmukh (Demo)', 'aarav.deshmukh.demo@example.invalid', 'aarav.deshmukh.demo@example.invalid',
        '+91-9000000101', '919000000101', 'Pune, MH', 'Pune, MH',
        'B.E. Mechanical', 'Production & Quality', 'Demo Auto Fasteners Pvt Ltd', 'Senior QA Engineer',
        4.2, 4.0, 'Auto Ancillary & Sheet Metal', 6.20, 7.80, 30, 'Naukri'
    ),
    (
        'JCPL-CAN-010002', 'Priya Nair (Demo)', 'priya.nair.demo@example.invalid', 'priya.nair.demo@example.invalid',
        '+91-9000000102', '919000000102', 'Thane, MH', 'Mumbai, MH',
        'B.Tech Mechanical + MBA', 'Supply Chain Management', 'Demo Precision Metals Ltd', 'Sourcing Specialist',
        5.5, 5.0, 'Industrial Hardware Manufacturing', 9.00, 11.20, 45, 'LinkedIn'
    ),
    (
        'JCPL-CAN-010003', 'Vikram Kulkarni (Demo)', 'vikram.kulkarni.demo@example.invalid', 'vikram.kulkarni.demo@example.invalid',
        '+91-9000000103', '919000000103', 'Pimpri-Chinchwad, MH', 'Pune, MH',
        'Diploma Mechanical', 'CNC & Tooling', 'Demo Toolcraft Industries', 'CNC Setter',
        4.8, 4.5, 'Precision Machining', 4.40, 5.60, 15, 'Employee Referral'
    )
ON CONFLICT (candidate_code) DO NOTHING;

-- 6. Sample Fictional Applications & Interviews
INSERT INTO public.applications (candidate_id, job_id, status, source, remarks)
SELECT c.id, j.id, 'Shortlisted', c.source, 'Strong IATF 16949 & PPAP profile (demo record).'
FROM public.candidates c, public.jobs j
WHERE c.candidate_code = 'JCPL-CAN-010001' AND j.job_code = 'JCPL-JOB-2026-1002'
ON CONFLICT (candidate_id, job_id) DO NOTHING;

INSERT INTO public.applications (candidate_id, job_id, status, source, remarks)
SELECT c.id, j.id, 'Interview Scheduled', c.source, 'Shortlisted by Strategic Sourcing lead (demo record).'
FROM public.candidates c, public.jobs j
WHERE c.candidate_code = 'JCPL-CAN-010002' AND j.job_code = 'JCPL-JOB-2026-1003'
ON CONFLICT (candidate_id, job_id) DO NOTHING;

INSERT INTO public.applications (candidate_id, job_id, status, source, remarks)
SELECT c.id, j.id, 'Applied', c.source, 'Pending initial screening (demo record).'
FROM public.candidates c, public.jobs j
WHERE c.candidate_code = 'JCPL-CAN-010003' AND j.job_code = 'JCPL-JOB-2026-1001'
ON CONFLICT (candidate_id, job_id) DO NOTHING;

INSERT INTO public.interviews (
    application_id, round_name, interview_date, interview_time, duration_minutes,
    interviewer_name, interview_mode, office_location, status
)
SELECT
    a.id,
    'Technical Round 1',
    CURRENT_DATE + INTERVAL '2 days',
    '11:00:00',
    45,
    'Head - Strategic Sourcing',
    'In-Person',
    'Mumbai Corporate Office - Conf Room B',
    'Scheduled'
FROM public.applications a
JOIN public.candidates c ON c.id = a.candidate_id
WHERE c.candidate_code = 'JCPL-CAN-010002'
AND NOT EXISTS (SELECT 1 FROM public.interviews i WHERE i.application_id = a.id);
