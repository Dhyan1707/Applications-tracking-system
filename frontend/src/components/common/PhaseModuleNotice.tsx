import React from "react";
import Link from "next/link";
import { ArrowLeft, Clock, Lock } from "lucide-react";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Card, CardContent, CardHeader, CardTitle } from "@/components/ui/card";

interface PhaseModuleNoticeProps {
  title: string;
  phase: number;
  summary: string;
  plannedCapabilities: string[];
  externalDependencies?: string[];
}

export function PhaseModuleNotice({
  title,
  phase,
  summary,
  plannedCapabilities,
  externalDependencies,
}: PhaseModuleNoticeProps) {
  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between gap-3">
        <div>
          <div className="flex items-center gap-2">
            <h1 className="text-xl font-semibold tracking-tight text-foreground">
              {title}
            </h1>
            <Badge variant="secondary">Phase {phase} Scheduled</Badge>
          </div>
          <p className="mt-1 text-xs text-muted-foreground">{summary}</p>
        </div>
        <Link href="/dashboard">
          <Button variant="outline" size="sm">
            <ArrowLeft className="h-3.5 w-3.5" />
            Back to Dashboard
          </Button>
        </Link>
      </div>

      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-sm">
            <Clock className="h-4 w-4 text-primary" />
            Module Scope & Implementation Status
          </CardTitle>
        </CardHeader>
        <CardContent className="space-y-4 text-xs">
          <p className="text-muted-foreground">
            The database schema and Row Level Security policies for this module are provisioned in{" "}
            <code className="rounded bg-muted px-1.5 py-0.5 font-mono">database/migrations/</code>.
            Backend APIs and interactive UI controls are scheduled for Phase {phase} after Phase 1 verification.
          </p>

          <div>
            <h4 className="mb-2 font-semibold text-foreground">Planned Capabilities</h4>
            <ul className="list-disc space-y-1 pl-5 text-muted-foreground">
              {plannedCapabilities.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          </div>

          {externalDependencies && externalDependencies.length > 0 && (
            <div className="rounded-md border border-border bg-muted/40 p-3.5">
              <div className="flex items-center gap-1.5 font-semibold text-foreground">
                <Lock className="h-3.5 w-3.5 text-primary" />
                External Credentials / Approvals Required
              </div>
              <ul className="mt-1.5 list-disc space-y-1 pl-5 text-muted-foreground">
                {externalDependencies.map((dep) => (
                  <li key={dep}>{dep}</li>
                ))}
              </ul>
            </div>
          )}
        </CardContent>
      </Card>
    </div>
  );
}
