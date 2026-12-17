import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function JobsPage() {
  return (
    <PhaseModuleNotice
      title="Job Openings"
      phase={2}
      summary="Manage manufacturing requisitions, vacancies, required skills, and job-specific ATS weights."
      plannedCapabilities={[
        "Auto-generated JCPL-JOB-YYYY-NNNN identifiers with Draft, Open, On Hold, Closed, and Cancelled statuses",
        "Create, edit, duplicate, archive, reopen, and close job openings",
        "Custom ATS scoring weight configuration (must total 100%)",
        "View associated candidates and applications per job",
      ]}
    />
  );
}
