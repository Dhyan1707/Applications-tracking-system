import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function RolesPermissionsPage() {
  return (
    <PhaseModuleNotice
      title="Roles and Permissions"
      phase={5}
      summary="Inspect and govern HR_ADMIN and HR_EXECUTIVE permission matrices enforced by PostgreSQL RLS and FastAPI."
      plannedCapabilities={[
        "View role-to-permission mappings synced with public.roles and public.permissions",
        "Audit permission changes with immutable logging",
      ]}
    />
  );
}
