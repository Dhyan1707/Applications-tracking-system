import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function TemplatesPage() {
  return (
    <PhaseModuleNotice
      title="Message Templates"
      phase={4}
      summary="Manage email, WhatsApp, and offer letter communication templates."
      plannedCapabilities={[
        "Variable substitution ({{candidate_name}}, {{job_title}}, {{interview_date}})",
        "Live preview and test dispatch in sandbox mode",
      ]}
    />
  );
}
