import { PhaseModuleNotice } from "@/components/common/PhaseModuleNotice";

export default function BackupsPage() {
  return (
    <PhaseModuleNotice
      title="Database Backups"
      phase={5}
      summary="Monitor scheduled daily PostgreSQL backups and separate encrypted resume/offer storage backups."
      plannedCapabilities={[
        "Backup status dashboard, last successful backup, retention policy, and failure alerts",
        "Authorized manual backup triggers and periodic recovery drill logs",
      ]}
      externalDependencies={[
        "Encrypted off-site object storage bucket & KMS key approved by JCPL IT.",
      ]}
    />
  );
}
