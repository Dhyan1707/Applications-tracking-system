import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function CandidatesPage() {
  return (
    <PhaseModuleNotice
      title="Candidates"
      phase={2}
      summary="Centralized candidate database with duplicate prevention and multi-job application support."
      plannedCapabilities={[
        "Tabbed candidate detail view (Overview, Resume, Applications, ATS Evaluation, Interviews, Communication History, Offer Details, Activity History)",
        "Normalized email, phone, and SHA-256 resume hash duplicate detection",
        "Side-by-side manual duplicate review and history-preserving merge",
        "Private signed-URL resume preview and download",
      ]}
    />
  );
}
