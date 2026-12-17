import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function EmailManagementPage() {
  return (
    <PhaseModuleNotice
      title="Email Management"
      phase={4}
      summary="Authorized candidate email delivery, delivery logs, and recruitment mailbox auto-import."
      plannedCapabilities={[
        "Provider abstraction for Microsoft Graph API, Gmail API, and Development Mock Sandbox",
        "Delivery logs, duplicate prevention, rate limiting, and retry handling",
        "OAuth-based recruitment mailbox attachment ingestion",
      ]}
      externalDependencies={[
        "Microsoft Graph API (Azure AD App Registration) or Gmail API OAuth credentials from JCPL IT.",
      ]}
    />
  );
}
