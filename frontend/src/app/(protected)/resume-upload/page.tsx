import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function ResumeUploadPage() {
  return (
    <PhaseModuleNotice
      title="Resume Upload"
      phase={2}
      summary="Drag-and-drop single and bulk resume uploader (up to 100 PDF/DOCX files per batch)."
      plannedCapabilities={[
        "Private Supabase Storage upload with MIME validation and SHA-256 duplicate detection",
        "Per-file progress, retry on failure, and safe cancellation",
        "ClamAV malware scanning hook before parsing queue dispatch",
      ]}
    />
  );
}
