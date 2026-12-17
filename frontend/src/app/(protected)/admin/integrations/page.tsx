import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function IntegrationsPage() {
  return (
    <PhaseModuleNotice
      title="Integrations"
      phase={5}
      summary="Manage external provider connections honestly: Email OAuth, WhatsApp Cloud API, Naukri, and LinkedIn adapters."
      plannedCapabilities={[
        "Connection status indicators (Not Configured, Awaiting Provider Approval, Mock Sandbox, Connected)",
        "Last synchronization timestamps, import logs, and connection revocation",
        "Zero-scraping policy: Naukri and LinkedIn remain Awaiting Provider Approval until official partner APIs are supplied",
      ]}
      externalDependencies={[
        "Microsoft Graph / Gmail OAuth, Meta WhatsApp Cloud API, Naukri Partner API, LinkedIn RSC Partner API",
      ]}
    />
  );
}
