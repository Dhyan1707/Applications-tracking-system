import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function InterviewsPage() {
  return (
    <PhaseModuleNotice
      title="Interview Scheduling"
      phase={4}
      summary="Schedule, reschedule, and cancel interviews with calendar views and automated reminders."
      plannedCapabilities={[
        "Schedule In-Person, Online, and Telephonic rounds without granting portal access to interviewers",
        "Calendar view and upcoming interview schedule",
        "Email & WhatsApp invitation and reminder triggers",
      ]}
    />
  );
}
