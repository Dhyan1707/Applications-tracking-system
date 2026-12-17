import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function WhatsAppPage() {
  return (
    <PhaseModuleNotice
      title="WhatsApp Notifications"
      phase={5}
      summary="Official WhatsApp Business Cloud API notifications with opt-in verification."
      plannedCapabilities={[
        "Candidate opt-in verification and opt-out enforcement",
        "Approved template selection, preview, delivery status webhooks, and mock development provider",
      ]}
      externalDependencies={[
        "Meta Business Manager approval, WhatsApp Phone Number ID, Permanent Token, and Webhook Verify Token.",
      ]}
    />
  );
}
