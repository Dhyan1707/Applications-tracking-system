"use client";

import React, { Suspense, useState } from "react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Eye, EyeOff, KeyRound, Lock, ShieldAlert, ShieldCheck } from "lucide-react";
import { toast } from "sonner";
import { createClient } from "@/lib/supabase/client";
import { apiRequest } from "@/lib/api-client";
import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";

function LoginFormContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const redirectTo = searchParams.get("redirectTo") || "/dashboard";

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [loading, setLoading] = useState(false);

  // MFA challenge state
  const [mfaStep, setMfaStep] = useState<{ factorId: string; challengeId: string } | null>(
    null
  );
  const [totpCode, setTotpCode] = useState("");

  const handlePasswordSignIn = async (e: React.FormEvent) => {
    e.preventDefault();
    setLoading(true);
    try {
      const supabase = createClient();
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim().toLowerCase(),
        password,
      });

      if (error || !data.session) {
        toast.error(error?.message || "Invalid HR credentials.");
        setLoading(false);
        return;
      }

      // Check if user has an active TOTP MFA factor enrolled
      const { data: factorsData } = await supabase.auth.mfa.listFactors();
      const verifiedTotp = factorsData?.totp?.find((f) => f.status === "verified");

      if (verifiedTotp) {
        const { data: challengeData, error: challengeErr } =
          await supabase.auth.mfa.challenge({ factorId: verifiedTotp.id });
        if (challengeErr || !challengeData) {
          toast.error("Failed to initiate MFA challenge.");
          setLoading(false);
          return;
        }
        setMfaStep({ factorId: verifiedTotp.id, challengeId: challengeData.id });
        toast.info("Enter the 6-digit code from your authenticator app.");
        setLoading(false);
        return;
      }

      await apiRequest("/auth/event", {
        method: "POST",
        body: JSON.stringify({ event: "login_success" }),
      }).catch(() => undefined);

      toast.success("Signed in to JCPL TalentHub.");
      router.replace(redirectTo);
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "Authentication failed.");
    } finally {
      setLoading(false);
    }
  };

  const handleMfaVerify = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!mfaStep) return;
    setLoading(true);
    try {
      const supabase = createClient();
      const { error } = await supabase.auth.mfa.verify({
        factorId: mfaStep.factorId,
        challengeId: mfaStep.challengeId,
        code: totpCode.trim(),
      });
      if (error) {
        toast.error(error.message || "Invalid MFA verification code.");
        setLoading(false);
        return;
      }

      await apiRequest("/auth/event", {
        method: "POST",
        body: JSON.stringify({ event: "mfa_verified" }),
      }).catch(() => undefined);

      toast.success("Multi-factor authentication verified.");
      router.replace(redirectTo);
    } catch (err) {
      toast.error(err instanceof Error ? err.message : "MFA verification failed.");
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="flex min-h-screen flex-col justify-between bg-slate-50 dark:bg-slate-950">
      <div className="mx-auto flex w-full max-w-md flex-1 flex-col justify-center px-4 py-10">
        <div className="rounded-xl border border-border bg-card p-8 shadow-sm">
          {/* Corporate Branding & Logo Placeholder */}
          <div className="mb-6 flex items-center gap-3">
            <div className="flex h-11 w-11 items-center justify-center rounded-lg bg-navy-900 text-sm font-bold tracking-wider text-white">
              JCPL
            </div>
            <div>
              <h1 className="text-lg font-semibold tracking-tight text-foreground">
                JCPL TalentHub
              </h1>
              <p className="text-xs text-muted-foreground">
                Intelligent Recruitment. Simplified.
              </p>
            </div>
          </div>

          <div className="mb-6 rounded-md border border-navy-900/15 bg-navy-900/5 px-3.5 py-2.5 text-xs text-foreground dark:border-primary/20 dark:bg-primary/10">
            <div className="flex items-start gap-2">
              <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0 text-navy-900 dark:text-primary" />
              <div>
                <p className="font-semibold">Restricted Internal System</p>
                <p className="mt-0.5 text-muted-foreground">
                  Authorized Jolly Clamps Private Limited HR personnel only. All access is
                  monitored and audited.
                </p>
              </div>
            </div>
          </div>

          {!mfaStep ? (
            <form onSubmit={handlePasswordSignIn} className="space-y-4">
              <div>
                <label
                  htmlFor="hr-email"
                  className="mb-1.5 block text-xs font-medium text-foreground"
                >
                  Official HR Email
                </label>
                <Input
                  id="hr-email"
                  type="email"
                  required
                  autoComplete="email"
                  placeholder="name@jollyclamps.com"
                  value={email}
                  onChange={(e) => setEmail(e.target.value)}
                />
              </div>

              <div>
                <div className="mb-1.5 flex items-center justify-between">
                  <label
                    htmlFor="hr-password"
                    className="block text-xs font-medium text-foreground"
                  >
                    Password
                  </label>
                  <Link
                    href="/forgot-password"
                    className="text-xs font-medium text-primary hover:underline"
                  >
                    Forgot password?
                  </Link>
                </div>
                <div className="relative">
                  <Input
                    id="hr-password"
                    type={showPassword ? "text" : "password"}
                    required
                    autoComplete="current-password"
                    placeholder="Enter your password"
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    className="pr-10"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((prev) => !prev)}
                    className="absolute inset-y-0 right-0 flex items-center px-3 text-muted-foreground hover:text-foreground"
                    aria-label={showPassword ? "Hide password" : "Show password"}
                  >
                    {showPassword ? (
                      <EyeOff className="h-4 w-4" />
                    ) : (
                      <Eye className="h-4 w-4" />
                    )}
                  </button>
                </div>
              </div>

              <Button type="submit" className="w-full" disabled={loading}>
                <Lock className="h-4 w-4" />
                {loading ? "Authenticating..." : "Sign In to HR Portal"}
              </Button>
            </form>
          ) : (
            <form onSubmit={handleMfaVerify} className="space-y-4">
              <div className="rounded-md border border-border bg-muted/50 p-3 text-xs text-muted-foreground">
                <div className="flex items-center gap-2 font-medium text-foreground">
                  <ShieldCheck className="h-4 w-4 text-primary" />
                  Multi-Factor Authentication Required
                </div>
                <p className="mt-1">
                  Enter the 6-digit verification code from your authenticator app.
                </p>
              </div>
              <div>
                <label
                  htmlFor="totp-code"
                  className="mb-1.5 block text-xs font-medium text-foreground"
                >
                  Authenticator Code
                </label>
                <Input
                  id="totp-code"
                  type="text"
                  inputMode="numeric"
                  pattern="[0-9]{6}"
                  maxLength={6}
                  required
                  placeholder="000000"
                  value={totpCode}
                  onChange={(e) => setTotpCode(e.target.value)}
                />
              </div>
              <div className="flex gap-2">
                <Button
                  type="button"
                  variant="outline"
                  className="w-1/3"
                  onClick={() => {
                    setMfaStep(null);
                    setTotpCode("");
                  }}
                >
                  Back
                </Button>
                <Button type="submit" className="w-2/3" disabled={loading}>
                  <KeyRound className="h-4 w-4" />
                  {loading ? "Verifying..." : "Verify Code"}
                </Button>
              </div>
            </form>
          )}

          <div className="mt-6 border-t border-border pt-4 text-center text-xs text-muted-foreground">
            Invite-only access. Contact your JCPL HR Administrator to request provisioning.
          </div>
        </div>
      </div>

      <footer className="py-4 text-center text-xs text-muted-foreground">
        Jolly Clamps Private Limited &middot; Internal Recruitment Platform &middot; Private Access Only
      </footer>
    </div>
  );
}

export default function LoginPage() {
  return (
    <Suspense fallback={<div className="min-h-screen bg-slate-50 dark:bg-slate-950" />}>
      <LoginFormContent />
    </Suspense>
  );
}
