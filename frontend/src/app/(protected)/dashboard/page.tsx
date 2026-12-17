"use client";

import React from "react";
import Link from "next/link";
import { useQuery } from "@tanstack/react-query";
import {
  AlertTriangle,
  Briefcase,
  CalendarClock,
  CheckCircle2,
  Cpu,
  FileCheck2,
  FileSpreadsheet,
  FileText,
  Plus,
  RefreshCw,
  Upload,
  UserPlus,
  Users,
} from "lucide-react";
import { apiRequest } from "@/lib/api-client";
import { formatDate, formatDateTime } from "@/lib/utils";
import type { DashboardSummary } from "@/types/api";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";
import { Skeleton } from "@/components/ui/skeleton";

const QUICK_ACTIONS = [
  { label: "Create Job", href: "/jobs", icon: Plus },
  { label: "Add Candidate", href: "/candidates", icon: UserPlus },
  { label: "Upload Resume", href: "/resume-upload", icon: Upload },
  { label: "Bulk Upload", href: "/resume-upload", icon: FileText },
  { label: "Schedule Interview", href: "/interviews", icon: CalendarClock },
  { label: "Import Excel", href: "/data/import", icon: FileSpreadsheet },
];

export default function DashboardPage() {
  const { data, isLoading, isError, error, refetch, isFetching } = useQuery({
    queryKey: ["dashboard", "summary"],
    queryFn: () => apiRequest<DashboardSummary>("/dashboard/summary"),
  });

  if (isLoading) {
    return (
      <div className="space-y-6">
        <Skeleton className="h-8 w-64" />
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {Array.from({ length: 8 }).map((_, i) => (
            <Skeleton key={i} className="h-24 w-full" />
          ))}
        </div>
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
          <Skeleton className="h-72 w-full lg:col-span-2" />
          <Skeleton className="h-72 w-full" />
        </div>
      </div>
    );
  }

  if (isError || !data) {
    return (
      <Card>
        <CardContent className="flex flex-col items-center justify-center py-12 text-center">
          <AlertTriangle className="h-10 w-10 text-destructive" />
          <h2 className="mt-3 text-base font-semibold">Unable to Load Dashboard Data</h2>
          <p className="mt-1 max-w-md text-xs text-muted-foreground">
            {error instanceof Error
              ? error.message
              : "Could not retrieve operational metrics from the backend service."}
          </p>
          <Button className="mt-4" onClick={() => refetch()}>
            <RefreshCw className="h-4 w-4" />
            Retry
          </Button>
        </CardContent>
      </Card>
    );
  }

  const m = data.metrics;
  const kpiCards = [
    { label: "Total Candidates", value: m.total_candidates, icon: Users },
    { label: "Active Job Openings", value: m.active_job_openings, icon: Briefcase },
    { label: "Total Applications", value: m.total_applications, icon: FileCheck2 },
    { label: "New Applications", value: m.new_applications, icon: Plus },
    { label: "Shortlisted Candidates", value: m.shortlisted_candidates, icon: CheckCircle2 },
    { label: "Upcoming Interviews", value: m.upcoming_interviews, icon: CalendarClock },
    { label: "Selected Candidates", value: m.selected_candidates, icon: CheckCircle2 },
    { label: "Offers Released", value: m.offers_released, icon: FileText },
    { label: "Offers Accepted", value: m.offers_accepted, icon: CheckCircle2 },
    { label: "Pending Resume Processing", value: m.pending_resume_processing, icon: Cpu },
    {
      label: "Failed Import Tasks",
      value: m.failed_import_tasks,
      icon: AlertTriangle,
      warn: m.failed_import_tasks > 0,
    },
  ];

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
        <div>
          <h1 className="text-xl font-semibold tracking-tight text-foreground">
            HR Operational Dashboard
          </h1>
          <p className="text-xs text-muted-foreground">
            Live recruitment metrics for Jolly Clamps Private Limited
          </p>
        </div>
        <Button
          variant="outline"
          size="sm"
          onClick={() => refetch()}
          disabled={isFetching}
        >
          <RefreshCw className={`h-3.5 w-3.5 ${isFetching ? "animate-spin" : ""}`} />
          Refresh
        </Button>
      </div>

      {/* Quick Actions */}
      <Card>
        <CardHeader className="pb-3">
          <CardTitle className="text-xs font-semibold uppercase tracking-wider text-muted-foreground">
            Quick Actions
          </CardTitle>
        </CardHeader>
        <CardContent className="flex flex-wrap gap-2">
          {QUICK_ACTIONS.map((action) => {
            const Icon = action.icon;
            return (
              <Link key={action.label} href={action.href}>
                <Button variant="outline" size="sm">
                  <Icon className="h-3.5 w-3.5 text-primary" />
                  {action.label}
                </Button>
              </Link>
            );
          })}
        </CardContent>
      </Card>

      {/* Operational KPI Grid */}
      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 md:grid-cols-3 xl:grid-cols-4">
        {kpiCards.map((kpi) => {
          const Icon = kpi.icon;
          return (
            <Card key={kpi.label}>
              <CardContent className="flex items-center justify-between p-4">
                <div>
                  <p className="text-xs font-medium text-muted-foreground">
                    {kpi.label}
                  </p>
                  <p
                    className={`mt-1 text-2xl font-semibold tracking-tight ${
                      kpi.warn ? "text-destructive" : "text-foreground"
                    }`}
                  >
                    {kpi.value}
                  </p>
                </div>
                <div className="flex h-9 w-9 items-center justify-center rounded-md bg-secondary text-secondary-foreground">
                  <Icon className="h-4 w-4" />
                </div>
              </CardContent>
            </Card>
          );
        })}
      </div>

      {/* Operational Tables & Feeds */}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
        {/* Recent Candidate Applications */}
        <Card className="lg:col-span-2">
          <CardHeader className="flex flex-row items-center justify-between border-b border-border py-4">
            <CardTitle>Recent Candidate Applications</CardTitle>
            <Link href="/applications" className="text-xs font-medium text-primary hover:underline">
              View all
            </Link>
          </CardHeader>
          <CardContent className="p-0">
            {data.recent_applications.length === 0 ? (
              <div className="py-10 text-center text-xs text-muted-foreground">
                No candidate applications recorded yet.
              </div>
            ) : (
              <div className="overflow-x-auto">
                <table className="w-full text-left text-xs">
                  <thead className="border-b border-border bg-muted/40 text-muted-foreground">
                    <tr>
                      <th className="px-4 py-2.5 font-medium">Candidate</th>
                      <th className="px-4 py-2.5 font-medium">Job Opening</th>
                      <th className="px-4 py-2.5 font-medium">Department</th>
                      <th className="px-4 py-2.5 font-medium">Status</th>
                      <th className="px-4 py-2.5 font-medium">Applied</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-border">
                    {data.recent_applications.map((app) => (
                      <tr key={app.id} className="hover:bg-muted/30">
                        <td className="px-4 py-2.5 font-medium text-foreground">
                          {app.candidate_name}
                        </td>
                        <td className="px-4 py-2.5 text-muted-foreground">
                          <span className="font-mono text-[11px]">{app.job_code}</span>{" "}
                          &middot; {app.job_title}
                        </td>
                        <td className="px-4 py-2.5 text-muted-foreground">
                          {app.department_name}
                        </td>
                        <td className="px-4 py-2.5">
                          <Badge variant="secondary">{app.status}</Badge>
                        </td>
                        <td className="px-4 py-2.5 text-muted-foreground">
                          {formatDate(app.applied_at)}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </CardContent>
        </Card>

        {/* Upcoming Interviews */}
        <Card>
          <CardHeader className="flex flex-row items-center justify-between border-b border-border py-4">
            <CardTitle>Upcoming Interview Schedule</CardTitle>
            <Link href="/interviews" className="text-xs font-medium text-primary hover:underline">
              Schedule
            </Link>
          </CardHeader>
          <CardContent className="divide-y divide-border p-0">
            {data.upcoming_interviews.length === 0 ? (
              <div className="py-10 text-center text-xs text-muted-foreground">
                No upcoming interviews scheduled.
              </div>
            ) : (
              data.upcoming_interviews.map((iv) => (
                <div key={iv.id} className="px-4 py-3 text-xs">
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-semibold text-foreground">
                      {iv.candidate_name}
                    </span>
                    <Badge variant="outline">{iv.interview_mode}</Badge>
                  </div>
                  <p className="mt-0.5 text-muted-foreground">
                    {iv.job_title} &middot; {iv.round_name}
                  </p>
                  <p className="mt-1 text-[11px] text-muted-foreground">
                    {formatDate(iv.interview_date)} at {iv.interview_time.slice(0, 5)} &middot;{" "}
                    {iv.interviewer_name}
                  </p>
                </div>
              ))
            )}
          </CardContent>
        </Card>
      </div>

      {/* Recent HR Activities */}
      <Card>
        <CardHeader className="border-b border-border py-4">
          <CardTitle>Recent HR Activities</CardTitle>
        </CardHeader>
        <CardContent className="divide-y divide-border p-0">
          {data.recent_activities.length === 0 ? (
            <div className="py-8 text-center text-xs text-muted-foreground">
              No recent HR activity logs recorded.
            </div>
          ) : (
            data.recent_activities.map((act) => (
              <div
                key={act.id}
                className="flex flex-col justify-between gap-1 px-4 py-3 text-xs sm:flex-row sm:items-center"
              >
                <div>
                  <span className="font-medium text-foreground">{act.summary}</span>
                  <span className="ml-2 text-muted-foreground">
                    ({act.actor_email || "system"})
                  </span>
                </div>
                <span className="text-[11px] text-muted-foreground">
                  {formatDateTime(act.created_at)}
                </span>
              </div>
            ))
          )}
        </CardContent>
      </Card>
    </div>
  );
}
