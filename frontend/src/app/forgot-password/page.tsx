"use client";

import React, { useState } from "react";
import Link from "next/link";
import { ArrowLeft, MailCheck } from "lucide-react";
import { toast } from "sonner";
import { createClient } from "@/lib/supabase/client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";

export default function ForgotPasswordPage() {
  const [email, setEmail] = useState("");
  const [submitted, setSubmitted] = useState(false);
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    try {
      const supabase = createClient();
      await supabase.auth.resetPasswordForEmail(email.trim().toLowerCase(), {
        redirectTo: `${window.location.origin}/login`,
      });
      setSubmitted(true);
      toast.success("If your HR email is registered, a reset link has been sent.");
    } catch {
      toast.error("Unable to process password reset request.");
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="flex min-h-screen items-center justify-center bg-slate-50 px-4 dark:bg-slate-950">
      <div className="w-full max-w-md rounded-xl border border-border bg-card p-8 shadow-sm">
        <div className="mb-6">
          <h1 className="text-lg font-semibold text-foreground">Reset HR Password</h1>
          <p className="mt-1 text-xs text-muted-foreground">
            Enter your authorized Jolly Clamps HR email address to receive password reset instructions.
          </p>
        </div>

        {submitted ? (
          <div className="space-y-4">
            <div className="rounded-md border border-emerald-500/30 bg-emerald-500/10 p-4 text-xs text-foreground">
              <div className="flex items-center gap-2 font-semibold">
                <MailCheck className="h-4 w-4 text-emerald-600" />
                Check your official inbox
              </div>
              <p className="mt-1 text-muted-foreground">
                If an authorized HR account matches that address, password recovery instructions have been dispatched.
              </p>
            </div>
            <Link href="/login" className="inline-flex items-center gap-1.5 text-xs font-medium text-primary hover:underline">
              <ArrowLeft className="h-3.5 w-3.5" />
              Return to HR Login
            </Link>
          </div>
        ) : (
          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label htmlFor="reset-email" className="mb-1.5 block text-xs font-medium text-foreground">
                Official HR Email
              </label>
              <Input
                id="reset-email"
                type="email"
                required
                placeholder="name@jollyclamps.com"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
              />
            </div>
            <Button type="submit" className="w-full" disabled={loading}>
              {loading ? "Sending..." : "Send Reset Instructions"}
            </Button>
            <div className="text-center">
              <Link href="/login" className="inline-flex items-center gap-1.5 text-xs font-medium text-muted-foreground hover:text-foreground">
                <ArrowLeft className="h-3.5 w-3.5" />
                Back to Login
              </Link>
            </div>
          </form>
        )}
      </div>
    </div>
  );
}
