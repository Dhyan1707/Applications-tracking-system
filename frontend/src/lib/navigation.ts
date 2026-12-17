import {
  Activity,
  Briefcase,
  Building2,
  CalendarClock,
  Cpu,
  DatabaseBackup,
  FileCheck2,
  FileSpreadsheet,
  FileText,
  HardDriveUpload,
  LayoutDashboard,
  Mail,
  MessageSquare,
  Plug,
  Settings,
  ShieldCheck,
  Upload,
  UserCog,
  Users,
  type LucideIcon,
} from "lucide-react";

export interface NavItem {
  label: string;
  href: string;
  icon: LucideIcon;
  adminOnly?: boolean;
  phase?: number;
}

export interface NavGroup {
  title: string;
  items: NavItem[];
}

export const SIDEBAR_NAVIGATION: NavGroup[] = [
  {
    title: "MAIN",
    items: [
      { label: "Dashboard", href: "/dashboard", icon: LayoutDashboard, phase: 1 },
      { label: "Departments", href: "/departments", icon: Building2, phase: 1 },
      { label: "Job Openings", href: "/jobs", icon: Briefcase, phase: 2 },
      { label: "Candidates", href: "/candidates", icon: Users, phase: 2 },
      { label: "Applications", href: "/applications", icon: FileCheck2, phase: 2 },
    ],
  },
  {
    title: "RECRUITMENT",
    items: [
      { label: "Resume Upload", href: "/resume-upload", icon: Upload, phase: 2 },
      { label: "Resume Processing", href: "/resume-processing", icon: Cpu, phase: 3 },
      { label: "Interview Scheduling", href: "/interviews", icon: CalendarClock, phase: 4 },
      { label: "Offer Letters", href: "/offers", icon: FileText, phase: 4 },
    ],
  },
  {
    title: "COMMUNICATION",
    items: [
      { label: "Email Management", href: "/communications/email", icon: Mail, phase: 4 },
      { label: "WhatsApp Notifications", href: "/communications/whatsapp", icon: MessageSquare, phase: 5 },
      { label: "Message Templates", href: "/communications/templates", icon: FileText, phase: 4 },
    ],
  },
  {
    title: "DATA MANAGEMENT",
    items: [
      { label: "Excel Import", href: "/data/import", icon: HardDriveUpload, phase: 3 },
      { label: "Excel Export", href: "/data/export", icon: FileSpreadsheet, phase: 3 },
    ],
  },
  {
    title: "ADMINISTRATION",
    items: [
      { label: "Integrations", href: "/admin/integrations", icon: Plug, adminOnly: true, phase: 5 },
      { label: "HR User Management", href: "/admin/users", icon: UserCog, adminOnly: true, phase: 5 },
      { label: "Roles and Permissions", href: "/admin/roles", icon: ShieldCheck, adminOnly: true, phase: 5 },
      { label: "Activity and Audit Logs", href: "/admin/audit-logs", icon: Activity, adminOnly: true, phase: 5 },
      { label: "Database Backups", href: "/admin/backups", icon: DatabaseBackup, adminOnly: true, phase: 5 },
      { label: "Settings", href: "/admin/settings", icon: Settings, adminOnly: true, phase: 5 },
    ],
  },
];
