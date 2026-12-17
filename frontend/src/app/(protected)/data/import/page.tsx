import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function ExcelImportPage() {
  return (
    <PhaseModuleNotice
      title="Excel Import"
      phase={3}
      summary="Standardized XLSX/CSV candidate import with column mapping, validation, and duplicate checks."
      plannedCapabilities={[
        "Download standard JCPL import template",
        "Column mapping, row-level validation preview, and duplicate candidate flagging",
        "Error summary report generation",
      ]}
    />
  );
}
