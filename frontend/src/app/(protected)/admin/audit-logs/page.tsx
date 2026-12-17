import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function AuditLogsPage() {
  return (
    <PhaseModuleNotice
      title="Activity and Audit Logs"
      phase={5}
      summary="Restricted, append-only audit trail for logins, candidate merges, exports, offers, and admin changes."
      plannedCapabilities={[
        "Filter append-only audit events by user, entity type, action, and date range",
        "Automatic redaction of passwords, API keys, tokens, and raw resume contents",
      ]}
    />
  );
}
