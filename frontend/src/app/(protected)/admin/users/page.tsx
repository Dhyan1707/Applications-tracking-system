import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function HRUsersPage() {
  return (
    <PhaseModuleNotice
      title="HR User Management"
      phase={5}
      summary="Invite authorized JCPL HR employees, assign roles, and immediately revoke disabled accounts."
      plannedCapabilities={[
        "Invite-only Supabase Auth onboarding restricted to allowlisted HR domains",
        "Assign HR_ADMIN or HR_EXECUTIVE roles",
        "Immediate access revocation (is_active=false + revoked_at) enforced at API and RLS layers",
      ]}
    />
  );
}
