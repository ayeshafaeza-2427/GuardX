"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { Card, DemoDisclaimerBanner, LoadingState, StatusPill } from "@/components/UiStates";
import { SosHoldButton } from "@/components/SosHoldButton";
import { SafetyMapCanvas } from "@/components/SafetyMapCanvas";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { guardxService } from "@/services/guardx-service";
import { contactsApi, sosApi, type BackendContact, type BackendSosEvent } from "@/services/phase2-api";
import type { CheckInItem, RiskAssessment, RouteOption, SafetyContact, SafetyResource } from "@/types/guardx";
import { scoreToTone } from "@/lib/utils";

export default function MobileSafetyDashboardPage() {
  const { showToast, isAuthenticated, user } = useGuardX();
  const [risk, setRisk] = useState<RiskAssessment | null>(null);
  const [contacts, setContacts] = useState<SafetyContact[]>([]);
  const [liveContacts, setLiveContacts] = useState<BackendContact[] | null>(null);
  const [activeSos, setActiveSos] = useState<BackendSosEvent | null>(null);
  const [checkIn, setCheckIn] = useState<CheckInItem | null>(null);
  const [routes, setRoutes] = useState<RouteOption[]>([]);
  const [resources, setResources] = useState<SafetyResource[]>([]);
  const [confirmed, setConfirmed] = useState(false);

  useEffect(() => {
    Promise.all([
      guardxService.getRiskAssessment(),
      guardxService.getContacts(),
      guardxService.getCheckIns(),
      guardxService.getRoutes(),
      guardxService.getSafetyResources(),
    ]).then(([r, c, ch, rt, res]) => {
      setRisk(r.data);
      setContacts(c.data);
      setCheckIn(ch.data[0] || null);
      setRoutes(rt.data.slice(0, 1));
      setResources(res.data);
    });
  }, []);

  useEffect(() => {
    if (!isAuthenticated) {
      setLiveContacts(null);
      setActiveSos(null);
      return;
    }
    contactsApi.list().then(setLiveContacts).catch(() => setLiveContacts(null));
    sosApi.getActive().then(setActiveSos).catch(() => setActiveSos(null));
  }, [isAuthenticated]);

  if (!risk) return <LoadingState label="Loading Mobile Safety Dashboard..." />;
  const tone = scoreToTone(risk.score);

  return (
    <div className="max-w-xl mx-auto space-y-gutter-lg">
      {/* Status telemetry strip */}
      <div className="flex items-center justify-between text-[12px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant px-1">
        <span className="inline-flex items-center gap-1.5 text-safe">
          <Icon name="wifi" className="text-[15px]" />
          5G · GPS ±4m
        </span>
        <span className="inline-flex items-center gap-2">
          <span>82% Battery</span>
          <Link href="/medical" className="text-electric-cyan hover:underline">
            Offline Ready
          </Link>
        </span>
      </div>

      {/* Greeting + Status */}
      <div className="flex items-start justify-between gap-3">
        <div>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            {isAuthenticated && user
              ? `Good evening, ${user.full_name} · ${user.home_city || "GuardX Protected"}`
              : "Sign in to sync your live contacts, SOS incidents & location"}
          </p>
          <h1 className="font-headline text-display-lg-mobile">
            {activeSos ? "Emergency Active" : "You are protected"}
          </h1>
        </div>
        <StatusPill
          label={activeSos ? "SOS Active" : "Safe · Ready"}
          tone={activeSos ? "emergency" : "safe"}
          icon={activeSos ? "emergency_share" : "verified_user"}
        />
      </div>

      {activeSos ? (
        <Link
          href="/sos"
          className="block rounded-lg border border-emergency bg-emergency/15 p-3.5 text-body-sm hover:bg-emergency/25 transition-colors"
        >
          <strong className="text-emergency">Active SOS Incident ({activeSos.id.slice(0, 8)}):</strong> Tap to view
          live delivery statuses, cancel, or mark safe.
        </Link>
      ) : null}

      <DemoDisclaimerBanner text="Demo telemetry shown. Holding SOS triggers a safe simulation screen — no real emergency alerts are sent." />

      {/* Emergency SOS Hero Card (exact Stitch layout) */}
      <Card className="space-y-4">
        <div className="flex items-center justify-between">
          <h2 className="font-title text-title-md">Emergency SOS</h2>
          <span className="font-mono text-label-sm text-electric-cyan">SMS Fallback Armed</span>
        </div>

        <div className="py-2 flex justify-center">
          <SosHoldButton size="lg" />
        </div>

        <div className="grid grid-cols-3 gap-2">
          <Link
            href="/sos?mode=silent"
            className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container py-2.5 px-2 text-center hover:border-violet-accent transition-colors flex flex-col items-center gap-1"
          >
            <Icon name="visibility_off" className="text-[18px] text-violet-accent" />
            <span className="font-label text-[11px]">Discreet SOS</span>
          </Link>
          <button
            type="button"
            onClick={() => showToast("Voice trigger listener simulated (demo only). Say 'GuardX Help'.")}
            className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container py-2.5 px-2 text-center hover:border-electric-cyan transition-colors flex flex-col items-center gap-1"
          >
            <Icon name="mic" className="text-[18px] text-electric-cyan" />
            <span className="font-label text-[11px]">Voice Trigger</span>
          </button>
          <button
            type="button"
            onClick={() => showToast("Shake SOS sensitivity test triggered (demo simulation).")}
            className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container py-2.5 px-2 text-center hover:border-caution transition-colors flex flex-col items-center gap-1"
          >
            <Icon name="vibration" className="text-[18px] text-caution" />
            <span className="font-label text-[11px]">Shake SOS</span>
          </button>
        </div>
      </Card>

      {/* AI Safety Score Card */}
      <Card className="space-y-3">
        <div className="flex items-start justify-between gap-2">
          <div>
            <h2 className="font-title text-title-lg">AI Safety Score</h2>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              {risk.updatedLabel} · {risk.confidencePercent}% data confidence
            </p>
          </div>
          <div className="text-right">
            <span className={`font-mono text-[32px] font-bold tabular-nums ${tone.textClass}`}>{risk.score}</span>
            <span className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">/100</span>
          </div>
        </div>

        <div className="w-full h-2.5 rounded-full bg-light-surface-container-high dark:bg-dark-surface-container-high overflow-hidden">
          <div className={`h-full rounded-full ${tone.barClass}`} style={{ width: `${risk.score}%` }} />
        </div>

        <div className="flex flex-wrap gap-2">
          <StatusPill label="Well-lit corridor" tone="cyan" icon="wb_sunny" />
          <StatusPill label="3 Safe Zones <400m" tone="safe" icon="shield" />
        </div>

        <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
          Decision support based on lighting, transit activity, and historical patterns. Stay aware of surroundings.
        </p>
      </Card>

      {/* Evening Check-In Card */}
      <Card className="space-y-3">
        <div className="flex items-start justify-between gap-2">
          <div>
            <h2 className="font-title text-title-lg">{checkIn?.title || "Evening Check-In · 8:00 PM"}</h2>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              Destination: {checkIn?.destination || "Residence"} · Grace period {checkIn?.graceMinutes || 10} min
            </p>
          </div>
          <Icon name="schedule" className="text-[22px] text-caution" />
        </div>
        <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
          2 Safety Circle contacts will be notified automatically if unconfirmed by {checkIn?.escalationAt || "8:10 PM"}.
        </p>
        <button
          type="button"
          onClick={() => {
            setConfirmed(true);
            showToast("Safe arrival confirmed (demo state).");
          }}
          className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-lg hover:opacity-90 transition-opacity inline-flex items-center justify-center gap-2"
        >
          <Icon name="check_circle" className="text-[18px]" />
          {confirmed ? "Safe Arrival Confirmed ✓" : "Confirm Safe Arrival"}
        </button>
      </Card>

      {/* Nearby Safety Resources Map */}
      <Card className="space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="font-title text-title-md">Nearby Safety Resources</h2>
          <Link href="/map" className="text-label-sm font-label text-electric-cyan hover:underline">
            Full Map →
          </Link>
        </div>
        <SafetyMapCanvas
          routes={routes}
          resources={resources}
          heightClass="h-[190px]"
          overlayBottom={
            <div className="rounded-md bg-midnight-navy/90 border border-electric-cyan/30 px-3 py-2 flex items-center justify-between text-[12px]">
              <span className="text-white">UCSF Urgent Care · 320m</span>
              <span className="text-teal-accent font-label">2 Guardians Nearby</span>
            </div>
          }
        />
      </Card>

      {/* Quick Actions 2x2 */}
      <div className="space-y-2">
        <h2 className="font-title text-title-md">Quick Actions</h2>
        <div className="grid grid-cols-2 gap-gutter-sm">
          {[
            { label: "Safest Route", desc: "Compare well-lit paths", href: "/map", icon: "fork_right", color: "text-electric-cyan" },
            { label: "GuardX Copilot", desc: "AI guidance & drills", href: "/copilot", icon: "smart_toy", color: "text-violet-accent" },
            { label: "Evidence Vault", desc: "Encrypted incident log", href: "/evidence", icon: "lock", color: "text-teal-accent" },
            { label: "Report Hazard", desc: "Community safety alert", href: "/incidents", icon: "campaign", color: "text-caution" },
          ].map((a) => (
            <Link
              key={a.href}
              href={a.href}
              className="rounded-lg border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest dark:bg-dark-surface-container-low p-3.5 hover:border-electric-cyan transition-colors"
            >
              <Icon name={a.icon} className={`text-[22px] ${a.color} mb-2`} />
              <p className="font-title text-title-md">{a.label}</p>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">{a.desc}</p>
            </Link>
          ))}
        </div>
      </div>

      {/* Safety Circle List */}
      <Card className="space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="font-title text-title-md">
            Safety Circle {liveContacts !== null ? "(Live)" : "(Preview)"}
          </h2>
          <Link href="/circle" className="text-label-sm font-label text-safe hover:underline">
            {liveContacts !== null ? `${liveContacts.length} Saved` : "Manage →"}
          </Link>
        </div>
        <div className="space-y-2.5">
          {liveContacts !== null
            ? liveContacts.length === 0
              ? (
                <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                  No emergency contacts saved yet. Add contacts in{" "}
                  <Link href="/circle" className="text-electric-cyan underline">Safety Circle</Link>.
                </p>
              )
              : liveContacts.slice(0, 3).map((c) => (
                  <div key={c.id} className="flex items-center justify-between gap-3">
                    <div className="flex items-center gap-3 min-w-0">
                      <div className="w-9 h-9 rounded-full bg-light-surface-container-high dark:bg-dark-surface-container-high border border-electric-cyan/30 flex items-center justify-center font-label text-label-sm shrink-0">
                        {c.name.split(/\s+/).map((p) => p[0]?.toUpperCase()).slice(0, 2).join("") || "TC"}
                      </div>
                      <div className="min-w-0">
                        <p className="font-label text-label-md truncate">{c.name}</p>
                        <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant truncate">
                          {c.relationship_label} · {c.phone}
                        </p>
                      </div>
                    </div>
                    <span className="text-label-sm font-label text-safe">P{c.priority}</span>
                  </div>
                ))
            : contacts.slice(0, 3).map((c) => (
                <div key={c.id} className="flex items-center justify-between gap-3">
                  <div className="flex items-center gap-3 min-w-0">
                    <div className="w-9 h-9 rounded-full bg-light-surface-container-high dark:bg-dark-surface-container-high border border-electric-cyan/30 flex items-center justify-center font-label text-label-sm shrink-0">
                      {c.initials}
                    </div>
                    <div className="min-w-0">
                      <p className="font-label text-label-md truncate">{c.name}</p>
                      <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant truncate">
                        {c.relationship}
                      </p>
                    </div>
                  </div>
                  <span className="text-label-sm font-label text-light-on-surface-variant dark:text-dark-on-surface-variant">
                    Demo
                  </span>
                </div>
              ))}
        </div>
      </Card>
    </div>
  );
}
