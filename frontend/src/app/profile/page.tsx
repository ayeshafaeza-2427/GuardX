"use client";

import React, { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { AuthGate } from "@/components/AuthGate";
import { Card, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { authApi, profileApi, type SessionInfo } from "@/services/phase2-api";
import { apiRequest, ApiClientError, clearAuthTokens } from "@/lib/api-client";
import type { LanguageCode, SafetyMode } from "@/types/guardx";

function ProfileContent() {
  const { theme, toggleTheme, user, setUser, setLanguage, setSafetyMode, signOut, showToast } = useGuardX();
  const [fullName, setFullName] = useState(user?.full_name || "");
  const [phone, setPhone] = useState(user?.phone || "");
  const [homeCity, setHomeCity] = useState(user?.home_city || "");
  const [lang, setLang] = useState<LanguageCode>(user?.preferred_language || "en");
  const [mode, setMode] = useState<SafetyMode>(user?.safety_mode || "standard");
  const [sessions, setSessions] = useState<SessionInfo[]>([]);
  const [saving, setSaving] = useState(false);

  const loadSessions = useCallback(async () => {
    try {
      const list = await authApi.listSessions();
      setSessions(list);
    } catch {
      // ignore
    }
  }, []);

  useEffect(() => {
    if (user) {
      setFullName(user.full_name);
      setPhone(user.phone || "");
      setHomeCity(user.home_city || "");
      setLang(user.preferred_language);
      setMode(user.safety_mode);
    }
    loadSessions();
  }, [user, loadSessions]);

  if (!user) return <LoadingState label="Loading profile..." />;

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    try {
      const updated = await profileApi.updateMe({
        full_name: fullName.trim(),
        phone: phone.trim() || null,
        home_city: homeCity.trim() || null,
        preferred_language: lang,
        safety_mode: mode,
      });
      setUser(updated);
      setLanguage(updated.preferred_language);
      setSafetyMode(updated.safety_mode);
      showToast("Profile & preferences saved to database.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to save profile.");
    } finally {
      setSaving(false);
    }
  };

  const handleLogoutAll = async () => {
    try {
      const res = await authApi.logoutAll();
      setUser(null);
      showToast(`Revoked ${res.revoked_count} active session(s).`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to revoke sessions.");
    }
  };

  const initials = user.full_name
    .split(/\s+/)
    .map((p) => p[0]?.toUpperCase())
    .slice(0, 2)
    .join("");

  return (
    <div className="space-y-gutter-lg max-w-4xl mx-auto">
      <PageHeader
        title="Profile & Settings"
        subtitle="Persistent account profile, safety preferences, and active session security"
        right={
          <button
            type="button"
            onClick={toggleTheme}
            className="inline-flex items-center gap-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low px-3 py-2 font-label text-label-sm hover:border-electric-cyan"
          >
            <Icon name={theme === "dark" ? "light_mode" : "dark_mode"} className="text-[18px]" />
            {theme === "dark" ? "Light Theme" : "Dark Theme"}
          </button>
        }
      />

      <Card className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="w-14 h-14 rounded-full bg-midnight-navy border-2 border-electric-cyan/50 text-electric-cyan flex items-center justify-center font-headline text-title-lg">
            {initials || "GX"}
          </div>
          <div>
            <h2 className="font-headline text-headline-md">{user.full_name}</h2>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              {user.email} {user.phone ? `· ${user.phone}` : ""}
            </p>
            <div className="flex flex-wrap gap-2 mt-2">
              <StatusPill label={`Role: ${user.role}`} tone="cyan" />
              <StatusPill label={`Mode: ${user.safety_mode}`} tone="safe" />
            </div>
          </div>
        </div>
        <Link href="/medical" className="px-4 py-2 rounded-md border border-electric-cyan text-light-primary dark:text-electric-cyan font-label text-label-sm text-center">
          Medical Profile &amp; QR
        </Link>
      </Card>

      <Card className="space-y-4">
        <h2 className="font-title text-title-lg">Account &amp; Safety Preferences</h2>
        <form onSubmit={handleSave} className="grid grid-cols-1 md:grid-cols-2 gap-3">
          <div>
            <label className="block text-label-sm font-label mb-1">Full Name</label>
            <input
              type="text"
              value={fullName}
              onChange={(e) => setFullName(e.target.value)}
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
          </div>
          <div>
            <label className="block text-label-sm font-label mb-1">Phone</label>
            <input
              type="tel"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              placeholder="+1 415 555 0100"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
          </div>
          <div>
            <label className="block text-label-sm font-label mb-1">Home City</label>
            <input
              type="text"
              value={homeCity}
              onChange={(e) => setHomeCity(e.target.value)}
              placeholder="e.g., San Francisco"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
          </div>
          <div className="grid grid-cols-2 gap-2">
            <div>
              <label className="block text-label-sm font-label mb-1">Language</label>
              <select
                value={lang}
                onChange={(e) => setLang(e.target.value as LanguageCode)}
                className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
              >
                <option value="en">EN</option>
                <option value="hi">HI</option>
                <option value="te">TE</option>
                <option value="ur">UR</option>
              </select>
            </div>
            <div>
              <label className="block text-label-sm font-label mb-1">Safety Mode</label>
              <select
                value={mode}
                onChange={(e) => setMode(e.target.value as SafetyMode)}
                className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
              >
                <option value="standard">Standard</option>
                <option value="campus">Campus</option>
                <option value="solo">Solo</option>
                <option value="night">Night</option>
                <option value="elderly">Elderly</option>
              </select>
            </div>
          </div>
          <div className="md:col-span-2 pt-1">
            <button
              type="submit"
              disabled={saving}
              className="px-5 py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm hover:opacity-90 disabled:opacity-60"
            >
              {saving ? "Saving..." : "Save Profile Changes"}
            </button>
          </div>
        </form>
      </Card>

      {/* Active Sessions */}
      <Card className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 className="font-title text-title-lg">Active Sessions &amp; Security</h2>
          <div className="flex gap-2">
            <button
              type="button"
              onClick={signOut}
              className="px-3.5 py-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-electric-cyan"
            >
              Sign Out
            </button>
            <button
              type="button"
              onClick={handleLogoutAll}
              className="px-3.5 py-1.5 rounded-md border border-emergency/50 text-emergency font-label text-label-sm hover:bg-emergency/10"
            >
              Revoke All Sessions
            </button>
            <button
              type="button"
              onClick={async () => {
                if (!window.confirm("Permanently delete your account, contacts, Digital Twin, and encrypted Evidence Vault files?")) return;
                await apiRequest("/users/me", { method: "DELETE" });
                clearAuthTokens();
                setUser(null);
                showToast("Account and personal data permanently deleted.");
              }}
              className="px-3.5 py-1.5 rounded-md bg-emergency text-white font-label text-label-sm hover:opacity-90"
            >
              Delete My Account &amp; Data
            </button>
          </div>
        </div>
        <div className="divide-y divide-light-outline-variant/60 dark:divide-dark-outline-variant/60">
          {sessions.map((s) => (
            <div key={s.id} className="py-2.5 flex flex-wrap items-center justify-between gap-2 text-body-sm">
              <div>
                <p className="font-mono text-[12px]">
                  {s.is_current ? "Current Session" : `Session ${s.id.slice(0, 8)}`} · IP: {s.ip_address || "local"}
                </p>
                <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant truncate max-w-md">
                  {s.user_agent || "Unknown client"} · Created {new Date(s.created_at).toLocaleString()}
                </p>
              </div>
              <StatusPill label={s.revoked ? "Revoked" : "Active"} tone={s.revoked ? "neutral" : "safe"} />
            </div>
          ))}
        </div>
      </Card>
    </div>
  );
}

export default function ProfileSettingsPrivacyPage() {
  return (
    <AuthGate title="Sign in to manage your profile" description="Profile details, safety preferences, and session revocation require an authenticated account.">
      <ProfileContent />
    </AuthGate>
  );
}
