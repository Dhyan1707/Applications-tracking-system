import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function ResumeProcessingPage() {
  return (
    <PhaseModuleNotice
      title="Resume Processing"
      phase={3}
      summary="Celery background parsing queue (PyMuPDF, python-docx, Tesseract OCR, spaCy, RapidFuzz) with HR verification."
      plannedCapabilities={[
        "Automatic text extraction with OCR fallback for scanned PDFs",
        "Prompt-injection isolated structured extraction with non-AI deterministic fallback",
        "HR review and correction queue before confirming candidate profile creation",
      ]}
      externalDependencies={[
        "Optional OpenAI API integration requires JCPL DPA approval and OPENAI_API_KEY configuration.",
      ]}
    />
  );
}
