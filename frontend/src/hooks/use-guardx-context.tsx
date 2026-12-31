"use client";

import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from "react";
import { clearAuthTokens, getAccessToken } from "@/lib/api-client";
import { authApi, type AuthUser } from "@/services/phase2-api";
import type { LanguageCode, SafetyMode, UserRole } from "@/types/guardx";

interface GuardXContextValue {
  theme: "dark" | "light";
  toggleTheme: () => void;
  setTheme: (theme: "dark" | "light") => void;
  role: UserRole;
  setRole: (role: UserRole) => void;
  language: LanguageCode;
  setLanguage: (lang: LanguageCode) => void;
  safetyMode: SafetyMode;
  setSafetyMode: (mode: SafetyMode) => void;
  sidebarCollapsed: boolean;
  setSidebarCollapsed: (collapsed: boolean) => void;
  sosModalOpen: boolean;
  setSosModalOpen: (open: boolean) => void;
  unreadAlerts: number;
  setUnreadAlerts: React.Dispatch<React.SetStateAction<number>>;
  activeToast: string | null;
  showToast: (message: string) => void;
  // Phase 2 Real Auth Session
  user: AuthUser | null;
  authLoading: boolean;
  isAuthenticated: boolean;
  setUser: (user: AuthUser | null) => void;
  refreshUser: () => Promise<void>;
  signOut: () => Promise<void>;
}

const GuardXContext = createContext<GuardXContextValue | undefined>(undefined);

export function GuardXProvider({ children }: { children: React.ReactNode }) {
  const [theme, setThemeState] = useState<"dark" | "light">("dark");
  const [role, setRole] = useState<UserRole>("user");
  const [language, setLanguage] = useState<LanguageCode>("en");
  const [safetyMode, setSafetyMode] = useState<SafetyMode>("standard");
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);
  const [sosModalOpen, setSosModalOpen] = useState(false);
  const [unreadAlerts, setUnreadAlerts] = useState(2);
  const [activeToast, setActiveToast] = useState<string | null>(null);
  const [user, setUser] = useState<AuthUser | null>(null);
  const [authLoading, setAuthLoading] = useState(true);

  const showToast = useCallback((message: string) => {
    setActiveToast(message);
    window.setTimeout(() => {
      setActiveToast((curr) => (curr === message ? null : curr));
    }, 3600);
  }, []);

  const refreshUser = useCallback(async () => {
    const token = getAccessToken();
    if (!token) {
      setUser(null);
      setAuthLoading(false);
      return;
    }
    try {
      const me = await authApi.me();
      setUser(me);
      setLanguage(me.preferred_language);
      setSafetyMode(me.safety_mode);
      if (me.role === "admin" || me.role === "responder" || me.role === "guardian" || me.role === "user") {
        setRole(me.role);
      }
    } catch {
      clearAuthTokens();
      setUser(null);
    } finally {
      setAuthLoading(false);
    }
  }, []);

  const signOut = useCallback(async () => {
    try {
      await authApi.logout();
    } catch {
      clearAuthTokens();
    }
    setUser(null);
    setRole("user");
    showToast("Signed out and session revoked.");
  }, [showToast]);

  useEffect(() => {
    try {
      const savedTheme = window.localStorage.getItem("guardx-theme");
      if (savedTheme === "light" || savedTheme === "dark") {
        setThemeState(savedTheme);
      }
      const savedLang = window.localStorage.getItem("guardx-lang") as LanguageCode | null;
      if (savedLang && ["en", "hi", "te", "ur"].includes(savedLang)) {
        setLanguage(savedLang);
      }
    } catch {
      // Ignore storage errors
    }
    refreshUser();
  }, [refreshUser]);

  useEffect(() => {
    const root = document.documentElement;
    if (theme === "dark") {
      root.classList.add("dark");
    } else {
      root.classList.remove("dark");
    }
    try {
      window.localStorage.setItem("guardx-theme", theme);
    } catch {
      // Ignore storage errors
    }
  }, [theme]);

  const setTheme = useCallback((next: "dark" | "light") => setThemeState(next), []);
  const toggleTheme = useCallback(() => {
    setThemeState((prev) => (prev === "dark" ? "light" : "dark"));
  }, []);

  const handleSetLanguage = useCallback((next: LanguageCode) => {
    setLanguage(next);
    try {
      window.localStorage.setItem("guardx-lang", next);
    } catch {
      // Ignore
    }
  }, []);

  const value = useMemo<GuardXContextValue>(
    () => ({
      theme,
      toggleTheme,
      setTheme,
      role,
      setRole,
      language,
      setLanguage: handleSetLanguage,
      safetyMode,
      setSafetyMode,
      sidebarCollapsed,
      setSidebarCollapsed,
      sosModalOpen,
      setSosModalOpen,
      unreadAlerts,
      setUnreadAlerts,
      activeToast,
      showToast,
      user,
      authLoading,
      isAuthenticated: Boolean(user),
      setUser,
      refreshUser,
      signOut,
    }),
    [
      theme,
      toggleTheme,
      setTheme,
      role,
      language,
      handleSetLanguage,
      safetyMode,
      sidebarCollapsed,
      sosModalOpen,
      unreadAlerts,
      activeToast,
      showToast,
      user,
      authLoading,
      refreshUser,
      signOut,
    ]
  );

  return <GuardXContext.Provider value={value}>{children}</GuardXContext.Provider>;
}

export function useGuardX(): GuardXContextValue {
  const ctx = useContext(GuardXContext);
  if (!ctx) {
    throw new Error("useGuardX must be used inside GuardXProvider");
  }
  return ctx;
}
