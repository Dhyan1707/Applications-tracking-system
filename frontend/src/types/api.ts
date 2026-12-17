export type HRRoleCode = "HR_ADMIN" | "HR_EXECUTIVE";

export interface HRUserProfile {
  id: string;
  email: string;
  full_name: string;
  employee_code: string | null;
  role_code: HRRoleCode;
  role_name: string;
  permissions: string[];
  aal: string;
  is_active: boolean;
  mfa_enabled: boolean;
}

export interface Department {
  id: string;
  code: string;
  name: string;
  description: string | null;
  is_active: boolean;
  job_count: number;
  open_job_count: number;
  created_at: string;
  updated_at: string;
}

export interface AssociatedJobSummary {
  id: string;
  job_code: string;
  title: string;
  designation: string;
  status: string;
  vacancies: number;
  work_location: string;
}

export interface DepartmentDetail extends Department {
  jobs: AssociatedJobSummary[];
}

export interface DashboardMetrics {
  total_candidates: number;
  active_job_openings: number;
  total_applications: number;
  new_applications: number;
  shortlisted_candidates: number;
  upcoming_interviews: number;
  selected_candidates: number;
  offers_released: number;
  offers_accepted: number;
  pending_resume_processing: number;
  failed_import_tasks: number;
}

export interface RecentActivityItem {
  id: string;
  actor_email: string | null;
  action: string;
  entity_type: string;
  summary: string;
  created_at: string;
}

export interface UpcomingInterviewItem {
  id: string;
  candidate_name: string;
  job_title: string;
  round_name: string;
  interview_date: string;
  interview_time: string;
  interview_mode: string;
  interviewer_name: string;
  status: string;
}

export interface RecentApplicationItem {
  id: string;
  candidate_id: string;
  candidate_name: string;
  job_code: string;
  job_title: string;
  department_name: string;
  status: string;
  source: string;
  applied_at: string;
}

export interface DashboardSummary {
  metrics: DashboardMetrics;
  recent_activities: RecentActivityItem[];
  upcoming_interviews: UpcomingInterviewItem[];
  recent_applications: RecentApplicationItem[];
}
