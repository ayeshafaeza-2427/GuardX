"use client";

import React, { useState } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { GuardXLogo } from "@/components/GuardXLogo";
import { Icon } from "@/components/Icon";
import { SosHoldButton } from "@/components/SosHoldButton";
import { useGuardX } from "@/hooks/use-guardx-context";
import { useOnlineStatus } from "@/hooks/use-online-status";
import { cn } from "@/lib/utils";
import { API_CONFIG } from "@/lib/api-client";

interface NavItem {
  label: string;
  href: string;
  icon: string;
  group?: "personal" | "ops" | "admin";
}

const PERSONAL_NAV: NavItem[] = [
  { label: "Overview", href: "/", icon: "dashboard" },
  { label: "Mobile Dashboard", href: "/dashboard", icon: "smartphone" },
  { label: "Safety Map", href: "/map", icon: "map" },
  { label: "Journey Planner", href: "/journey", icon: "alt_route" },
  { label: "AI Risk & Twin", href: "/intelligence", icon: "psychology" },
  { label: "GuardX Copilot", href: "/copilot", icon: "smart_toy" },
  { label: "Smart Check-In", href: "/check-in", icon: "timer" },
  { label: "Safety Circle", href: "/circle", icon: "groups" },
  { label: "Family Safety", href: "/family", icon: "family_restroom" },
  { label: "Guardians", href: "/guardians", icon: "verified_user" },
  { label: "Incident Reports", href: "/incidents", icon: "campaign" },
  { label: "Evidence Vault", href: "/evidence", icon: "lock" },
  { label: "Medical & Offline", href: "/medical", icon: "medical_information" },
  { label: "Disaster Alerts", href: "/alerts", icon: "notifications_active" },
  { label: "Safety Analytics", href: "/analytics", icon: "insights" },
  { label: "Safety Modes", href: "/modes", icon: "shield_person" },
  { label: "Profile & Privacy", href: "/profile", icon: "manage_accounts" },
];

const OPS_NAV: NavItem[] = [
  { label: "Responder Hub", href: "/responder", icon: "local_police" },
  { label: "Admin Command", href: "/admin", icon: "admin_panel_settings" },
  { label: "Active SOS View", href: "/sos", icon: "emergency_share" },
  { label: "Onboarding", href: "/onboarding", icon: "waving_hand" },
  { label: "Login / Sign Up", href: "/auth", icon: "login" },
];

const MOBILE_BOTTOM_NAV: NavItem[] = [
  { label: "Home", href: "/dashboard", icon: "home" },
  { label: "Map", href: "/map", icon: "map" },
  { label: "Copilot", href: "/copilot", icon: "smart_toy" },
  { label: "Circle", href: "/circle", icon: "group" },
  { label: "Profile", href: "/profile", icon: "person" },
];

export function AppShell({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const online = useOnlineStatus();
  const {
    theme,
    toggleTheme,
    role,
    setRole,
    sidebarCollapsed,
    setSidebarCollapsed,
    sosModalOpen,
    setSosModalOpen,
    unreadAlerts,
    activeToast,
    user,
    isAuthenticated,
    signOut,
  } = useGuardX();
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  // Fullscreen routes without sidebar chrome
  const isStandalone = pathname === "/onboarding" || pathname === "/auth" || pathname === "/sos";
  if (isStandalone) {
    return (
      <div className="min-h-screen bg-light-background dark:bg-dark-background text-light-on-background dark:text-dark-on-background">
        {children}
        {activeToast ? (
          <div className="fixed bottom-5 right-5 z-50 rounded-lg border border-electric-cyan/40 bg-midnight-navy/95 px-4 py-3 text-body-sm text-white shadow-xl backdrop-blur-md">
            {activeToast}
          </div>
        ) : null}
      </div>
    );
  }

  const navContent = (
    <div className="flex flex-col h-full justify-between gap-4">
      <div className="flex flex-col gap-3 min-h-0">
        {/* Brand */}
        <div className="flex items-center justify-between gap-2 px-1">
          <Link href="/" className="flex items-center gap-2.5 min-w-0" onClick={() => setMobileMenuOpen(false)}>
            <GuardXLogo size="md" />
            {!sidebarCollapsed ? (
              <div className="min-w-0">
                <p className="font-headline text-[16px] leading-tight font-bold text-light-on-surface dark:text-dark-on-surface truncate">
                  GuardX
                </p>
                <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant truncate">
                  Personal Safety
                </p>
              </div>
            ) : null}
          </Link>
          <button
            type="button"
            onClick={() => setSidebarCollapsed(!sidebarCollapsed)}
            className="hidden lg:inline-flex p-1.5 rounded-md text-light-on-surface-variant dark:text-dark-on-surface-variant hover:bg-light-surface-container-high dark:hover:bg-dark-surface-container-high"
            aria-label={sidebarCollapsed ? "Expand sidebar" : "Collapse sidebar"}
          >
            <Icon name={sidebarCollapsed ? "chevron_right" : "chevron_left"} className="text-[18px]" />
          </button>
        </div>

        {/* Personal / Responder Mode Switcher (matches Stitch) */}
        {!sidebarCollapsed ? (
          <div className="grid grid-cols-2 gap-1 p-1 rounded-md bg-light-surface-container dark:bg-dark-surface-container-low border border-light-outline-variant dark:border-dark-outline-variant">
            <button
              type="button"
              onClick={() => setRole("user")}
              className={cn(
                "rounded px-2 py-1.5 font-label text-label-sm transition-colors",
                role === "user"
                  ? "bg-electric-cyan text-midnight-navy"
                  : "text-light-on-surface-variant dark:text-dark-on-surface-variant hover:text-electric-cyan"
              )}
            >
              Personal
            </button>
            <button
              type="button"
              onClick={() => setRole("responder")}
              className={cn(
                "rounded px-2 py-1.5 font-label text-label-sm transition-colors",
                role !== "user"
                  ? "bg-electric-cyan text-midnight-navy"
                  : "text-light-on-surface-variant dark:text-dark-on-surface-variant hover:text-electric-cyan"
              )}
            >
              Responder
            </button>
          </div>
        ) : null}

        {/* Nav Lists */}
        <nav className="flex-1 overflow-y-auto pr-1 space-y-4" aria-label="GuardX primary navigation">
          <div className="space-y-0.5">
            {PERSONAL_NAV.map((item) => {
              const active = pathname === item.href || (item.href === "/" && pathname === "/overview");
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={() => setMobileMenuOpen(false)}
                  className={cn(
                    "flex items-center gap-2.5 px-2.5 py-2 rounded-md text-body-sm font-medium transition-colors",
                    active
                      ? "bg-light-surface-container-high dark:bg-dark-surface-container-high text-light-primary dark:text-electric-cyan border border-light-outline-variant/60 dark:border-dark-outline-variant/80"
                      : "text-light-on-surface-variant dark:text-dark-on-surface-variant hover:bg-light-surface-container dark:hover:bg-dark-surface-container hover:text-light-on-surface dark:hover:text-dark-on-surface"
                  )}
                  title={sidebarCollapsed ? item.label : undefined}
                >
                  <Icon name={item.icon} className="text-[19px] shrink-0" />
                  {!sidebarCollapsed ? <span className="truncate">{item.label}</span> : null}
                </Link>
              );
            })}
          </div>

          <div className="pt-2 border-t border-light-outline-variant/60 dark:border-dark-outline-variant/60 space-y-0.5">
            {!sidebarCollapsed ? (
              <p className="px-2.5 pb-1 text-[10px] uppercase tracking-wider font-label text-light-on-surface-variant dark:text-dark-on-surface-variant">
                Operations & Access
              </p>
            ) : null}
            {OPS_NAV.map((item) => {
              const active = pathname === item.href;
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={() => setMobileMenuOpen(false)}
                  className={cn(
                    "flex items-center gap-2.5 px-2.5 py-2 rounded-md text-body-sm font-medium transition-colors",
                    active
                      ? "bg-light-surface-container-high dark:bg-dark-surface-container-high text-light-primary dark:text-electric-cyan border border-light-outline-variant/60 dark:border-dark-outline-variant/80"
                      : "text-light-on-surface-variant dark:text-dark-on-surface-variant hover:bg-light-surface-container dark:hover:bg-dark-surface-container hover:text-light-on-surface dark:hover:text-dark-on-surface"
                  )}
                  title={sidebarCollapsed ? item.label : undefined}
                >
                  <Icon name={item.icon} className="text-[19px] shrink-0" />
                  {!sidebarCollapsed ? <span className="truncate">{item.label}</span> : null}
                </Link>
              );
            })}
          </div>
        </nav>
      </div>

      {/* Sidebar footer card (matches Stitch) */}
      {!sidebarCollapsed ? (
        <div className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container-low p-3">
          <div className="flex items-center justify-between text-[11px] font-label">
            <span className={cn("inline-flex items-center gap-1.5", online ? "text-safe" : "text-caution")}>
              <span className={cn("w-2 h-2 rounded-full", online ? "bg-safe" : "bg-caution")} />
              {online ? "Synced · Online" : "Offline Mode"}
            </span>
            <span className="font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
              {API_CONFIG.useMockApi ? "DEMO" : "LIVE"}
            </span>
          </div>
          <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant mt-1">
            Offline SMS queue & local safety packet ready.
          </p>
        </div>
      ) : null}
    </div>
  );

  return (
    <div className="min-h-screen flex bg-light-surface dark:bg-dark-surface text-light-on-surface dark:text-dark-on-surface">
      {/* Desktop Sidebar */}
      <aside
        className={cn(
          "hidden lg:flex shrink-0 flex-col bg-light-surface-container-low dark:bg-dark-surface-container-lowest border-r border-light-outline-variant dark:border-dark-outline-variant p-3 sticky top-0 h-screen transition-all duration-200",
          sidebarCollapsed ? "w-[72px]" : "w-60"
        )}
      >
        {navContent}
      </aside>

      {/* Mobile Drawer */}
      {mobileMenuOpen ? (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          <div className="fixed inset-0 bg-black/60 backdrop-blur-sm" onClick={() => setMobileMenuOpen(false)} />
          <aside className="relative z-10 w-72 max-w-[85vw] h-full bg-light-surface-container-low dark:bg-dark-surface-container-lowest border-r border-light-outline-variant dark:border-dark-outline-variant p-3">
            <div className="flex justify-end mb-2">
              <button
                type="button"
                onClick={() => setMobileMenuOpen(false)}
                className="p-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant"
                aria-label="Close navigation menu"
              >
                <Icon name="close" className="text-[20px]" />
              </button>
            </div>
            <div className="h-[calc(100%-44px)]">{navContent}</div>
          </aside>
        </div>
      ) : null}

      {/* Main Content Area */}
      <div className="flex-1 flex flex-col min-w-0">
        {/* Top Bar */}
        <header className="sticky top-0 z-30 h-16 px-4 lg:px-6 flex items-center justify-between gap-3 bg-light-surface/90 dark:bg-dark-surface/90 backdrop-blur-md border-b border-light-outline-variant/60 dark:border-dark-outline-variant/60">
          <div className="flex items-center gap-3 min-w-0">
            <button
              type="button"
              onClick={() => setMobileMenuOpen(true)}
              className="lg:hidden p-2 rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low"
              aria-label="Open navigation menu"
            >
              <Icon name="menu" className="text-[20px]" />
            </button>
            <div className="hidden sm:flex items-center gap-2 rounded-full border border-safe/40 bg-safe-container/40 px-3 py-1 text-label-sm text-on-safe-container">
              <Icon name="verified_user" className="text-[14px]" />
              <span>Safe · Low Risk</span>
            </div>
            {API_CONFIG.useMockApi ? (
              <span className="hidden md:inline-flex items-center gap-1 rounded-full border border-caution/40 bg-caution-container/30 px-2.5 py-1 text-[11px] font-mono text-on-caution-container">
                MOCK MODE
              </span>
            ) : (
              <span className="hidden md:inline-flex items-center gap-1 rounded-full border border-deep-teal/40 bg-deep-teal/10 px-2.5 py-1 text-[11px] font-mono text-deep-teal dark:text-soft-lavender">
                CONNECTED
              </span>
            )}
            {!online ? (
              <span className="inline-flex items-center gap-1 rounded-full border border-caution/50 bg-caution-container/60 px-2.5 py-1 text-label-sm text-on-caution-container">
                <Icon name="wifi_off" className="text-[14px]" />
                Offline
              </span>
            ) : null}
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <button
              type="button"
              onClick={toggleTheme}
              className="w-9 h-9 rounded-full border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-high dark:bg-dark-surface-container-high flex items-center justify-center hover:border-electric-cyan transition-colors"
              aria-label={`Switch to ${theme === "dark" ? "light" : "dark"} mode`}
              title={`Switch to ${theme === "dark" ? "light" : "dark"} mode`}
            >
              <Icon name={theme === "dark" ? "light_mode" : "dark_mode"} className="text-[18px]" />
            </button>

            <Link
              href="/alerts"
              className="relative w-9 h-9 rounded-full border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-high dark:bg-dark-surface-container-high flex items-center justify-center hover:border-electric-cyan transition-colors"
              aria-label="Alerts and notifications"
            >
              <Icon name="notifications" className="text-[18px]" />
              {unreadAlerts > 0 ? (
                <span className="absolute -top-0.5 -right-0.5 min-w-[16px] h-4 px-1 rounded-full bg-electric-cyan text-midnight-navy font-mono text-[10px] font-bold flex items-center justify-center">
                  {unreadAlerts}
                </span>
              ) : null}
            </Link>

            {isAuthenticated && user ? (
              <div className="hidden sm:flex items-center gap-2">
                <Link
                  href="/profile"
                  className="inline-flex items-center gap-2 rounded-full border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low pl-1 pr-3 py-1 text-label-sm font-label hover:border-electric-cyan transition-colors"
                >
                  <span className="w-7 h-7 rounded-full bg-midnight-navy border border-electric-cyan/40 text-electric-cyan flex items-center justify-center text-[11px]">
                    {user.full_name
                      .split(/\s+/)
                      .map((p) => p[0]?.toUpperCase())
                      .slice(0, 2)
                      .join("") || "GX"}
                  </span>
                  <span className="max-w-[110px] truncate">{user.full_name}</span>
                </Link>
                <button
                  type="button"
                  onClick={signOut}
                  className="px-2.5 py-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant text-label-sm font-label hover:border-emergency hover:text-emergency transition-colors"
                  title="Sign out"
                >
                  Sign Out
                </button>
              </div>
            ) : (
              <Link
                href="/auth"
                className="hidden sm:inline-flex items-center gap-1.5 rounded-md border border-electric-cyan/50 text-light-primary dark:text-electric-cyan px-3 py-1.5 text-label-sm font-label hover:bg-electric-cyan/10 transition-colors"
              >
                <Icon name="login" className="text-[16px]" />
                Sign In
              </Link>
            )}

            <button
              type="button"
              onClick={() => setSosModalOpen(true)}
              className="inline-flex items-center gap-1.5 rounded-full bg-emergency text-white px-3.5 py-2 font-label text-label-sm hover:opacity-90 transition-opacity"
            >
              <Icon name="emergency_share" className="text-[16px]" />
              <span>Trigger SOS</span>
            </button>
          </div>
        </header>

        {/* Page Body */}
        <main className="flex-1 p-4 lg:p-6 pb-24 lg:pb-8 max-w-[1440px] w-full mx-auto">{children}</main>
      </div>

      {/* Mobile Bottom Navigation */}
      <nav
        className="lg:hidden fixed bottom-0 inset-x-0 z-40 h-16 bg-light-surface-container-lowest/95 dark:bg-dark-surface-container-lowest/95 backdrop-blur-md border-t border-light-outline-variant dark:border-dark-outline-variant grid grid-cols-5"
        aria-label="Mobile quick navigation"
      >
        {MOBILE_BOTTOM_NAV.map((item) => {
          const active = pathname === item.href || (pathname === "/" && item.href === "/dashboard");
          return (
            <Link
              key={item.href}
              href={item.href}
              className={cn(
                "flex flex-col items-center justify-center gap-0.5 text-[11px] font-label transition-colors",
                active
                  ? "text-light-primary dark:text-electric-cyan"
                  : "text-light-on-surface-variant dark:text-dark-on-surface-variant"
              )}
            >
              <Icon name={item.icon} className="text-[20px]" filled={active} />
              <span>{item.label}</span>
            </Link>
          );
        })}
      </nav>

      {/* Global Quick SOS Hold Modal */}
      {sosModalOpen ? (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4">
          <div className="fixed inset-0 bg-black/75 backdrop-blur-sm" onClick={() => setSosModalOpen(false)} />
          <div className="relative z-10 w-full max-w-md rounded-xl border border-emergency/50 bg-light-surface-container-lowest dark:bg-dark-surface-container-low p-6 text-center shadow-2xl">
            <div className="flex items-center justify-between mb-4">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-coral-red/15 border border-coral-red/40 px-2.5 py-1 text-label-sm text-coral-red">
                <Icon name="emergency_share" className="text-[14px]" />
                Instant One-Tap SOS
              </span>
              <button
                type="button"
                onClick={() => setSosModalOpen(false)}
                className="p-1 rounded-md hover:bg-light-surface-container-high dark:hover:bg-dark-surface-container-high"
                aria-label="Close SOS modal"
              >
                <Icon name="close" className="text-[20px]" />
              </button>
            </div>
            <h2 className="font-headline text-headline-md mb-1">Emergency SOS</h2>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant mb-6">
              Single tap immediately starts the GuardX emergency workflow: GPS capture, browser video recording when
              permitted, and trusted contact alerts.
            </p>
            <div className="flex justify-center mb-5">
              <SosHoldButton size="lg" />
            </div>
            <div className="grid grid-cols-2 gap-2 text-left">
              <a
                href="tel:112"
                className="rounded-md border border-coral-red/50 bg-coral-red/10 p-3 text-center hover:bg-coral-red/20 transition-colors"
              >
                <Icon name="call" className="text-[18px] text-coral-red mb-1" />
                <p className="font-label text-label-sm text-coral-red">Call 112 (India)</p>
              </a>
              <Link
                href="/sos"
                onClick={() => setSosModalOpen(false)}
                className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant p-3 text-center hover:border-soft-lavender transition-colors"
              >
                <Icon name="visibility_off" className="text-[18px] text-soft-lavender mb-1" />
                <p className="font-label text-label-sm">Open SOS Console</p>
              </Link>
            </div>
          </div>
        </div>
      ) : null}

      {/* Global Toast */}
      {activeToast ? (
        <div
          role="status"
          className="fixed bottom-20 lg:bottom-6 right-4 lg:right-6 z-50 rounded-lg border border-electric-cyan/40 bg-midnight-navy/95 px-4 py-3 text-body-sm text-white shadow-xl backdrop-blur-md max-w-sm flex items-center gap-2"
        >
          <Icon name="check_circle" className="text-[18px] text-electric-cyan shrink-0" />
          <span>{activeToast}</span>
        </div>
      ) : null}
    </div>
  );
}
