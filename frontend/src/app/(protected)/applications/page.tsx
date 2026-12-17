import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function ApplicationsPage() {
  return (
    <PhaseModuleNotice
      title="Applications"
      phase={2}
      summary="Table-based application status tracking with mandatory audit history and explainable ATS scores."
      plannedCapabilities={[
        "12-stage status dropdown tracking (Applied through Offer Accepted/Declined/Withdrawn)",
        "Mandatory status-change history recording previous status, new status, HR actor, timestamp, and remarks",
        "Per-application explainable ATS scoring breakdown",
      ]}
    />
  );
}
