import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function OffersPage() {
  return (
    <PhaseModuleNotice
      title="Offer Letters"
      phase={4}
      summary="Generate approved JCPL offer letters using docxtpl & ReportLab PDF with HR Admin approval gates."
      plannedCapabilities={[
        "Company-approved offer template selection and variable preview",
        "Draft -> Pending Approval -> Approved -> Released -> Accepted/Declined workflow",
        "Offer versioning and private storage archival",
      ]}
    />
  );
}
