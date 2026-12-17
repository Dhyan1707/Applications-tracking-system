"use client";

import React, { createContext, useCallback, useContext, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { createClient } from "@/lib/supabase/client";
import { apiRequest, ApiError } from "@/lib/api-client";
import type { HRUserProfile } from "@/types/api";

interface AuthContextValue {
  user: HRUserProfile | null;
  loading: boolean;
  error: string | null;
  refreshProfile: () => Promise<void>;
  signOut: () => Promise<void>;
  hasPermission: (permission: string) => boolean;
  isAdmin: boolean;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);

const SESSION_IDLE_TIMEOUT_MS = 60 * 60 * 1000; // 60 minutes

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const router = useRouter();
  const [user, setUser] = useState<HRUserProfile | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const signOut = useCallback(async () => {
    try {
      const supabase = createClient();
      await apiRequest("/auth/event", {
        method: "POST",
        body: JSON.stringify({ event: "logout" }),
      }).catch(() => undefined);
      await supabase.auth.signOut();
    } finally {
      setUser(null);
      router.replace("/login");
    }
  }, [router]);

  const refreshProfile = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const profile = await apiRequest<HRUserProfile>("/auth/me");
      setUser(profile);
    } catch (err) {
      if (err instanceof ApiError && (err.status === 401 || err.status === 403)) {
        setError(err.detail);
        setUser(null);
      } else {
        setError("Unable to verify HR session with backend API.");
      }
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    refreshProfile();
  }, [refreshProfile]);

  // Automatic idle session expiry enforcement on client
  useEffect(() => {
    if (!user) return;
    let timer: ReturnType<typeof setTimeout>;
    const resetTimer = () => {
      clearTimeout(timer);
      timer = setTimeout(() => {
        signOut();
      }, SESSION_IDLE_TIMEOUT_MS);
    };
    const events = ["mousedown", "keydown", "scroll", "touchstart"];
    events.forEach((ev) => window.addEventListener(ev, resetTimer, { passive: true }));
    resetTimer();
    return () => {
      clearTimeout(timer);
      events.forEach((ev) => window.removeEventListener(ev, resetTimer));
    };
  }, [user, signOut]);

  const hasPermission = useCallback(
    (permission: string) => {
      if (!user) return false;
      if (user.role_code === "HR_ADMIN") return true;
      return user.permissions.includes(permission);
    },
    [user]
  );

  return (
    <AuthContext.Provider
      value={{
        user,
        loading,
        error,
        refreshProfile,
        signOut,
        hasPermission,
        isAdmin: user?.role_code === "HR_ADMIN",
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error("useAuth must be used inside AuthProvider");
  }
  return ctx;
}
