import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function SettingsPage() {
  return (
    <PhaseModuleNotice
      title="Settings"
      phase={5}
      summary="Configure JCPL branding, upload size limits, session timeout, MFA policy, and retention rules."
      plannedCapabilities={[
        "Company branding configuration",
        "Configurable resume upload limits and retention schedules",
        "HR email allowlist and MFA enforcement policy management",
      ]}
    />
  );
}
