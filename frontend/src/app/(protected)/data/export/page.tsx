import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function ExcelExportPage() {
  return (
    <PhaseModuleNotice
      title="Excel Export"
      phase={3}
      summary="Export selected, filtered, or job-specific candidate records with formula-injection protection."
      plannedCapabilities={[
        "Custom column selection including application status and ATS match score",
        "Spreadsheet formula-injection sanitization (=, +, -, @ escaping)",
        "Automatic audit logging for every sensitive data export",
      ]}
    />
  );
}
