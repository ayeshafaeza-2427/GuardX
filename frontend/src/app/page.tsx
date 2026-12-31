"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { Card, DemoDisclaimerBanner, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { SafetyMapCanvas } from "@/components/SafetyMapCanvas";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { guardxService } from "@/services/guardx-service";
import type { CheckInItem, RiskAssessment, RouteOption, SafetyResource, LanguageCode } from "@/types/guardx";
import { scoreToTone } from "@/lib/utils";

export default function WebSafetyOverviewPage() {
  const router = useRouter();
  const { language, setLanguage, showToast } = useGuardX();
  const [loading, setLoading] = useState(true);
  const [risk, setRisk] = useState<RiskAssessment | null>(null);
  const [routes, setRoutes] = useState<RouteOption[]>([]);
  const [resources, setResources] = useState<SafetyResource[]>([]);
  const [checkIn, setCheckIn] = useState<CheckInItem | null>(null);
  const [checkInConfirmed, setCheckInConfirmed] = useState(false);
  const [copilotInput, setCopilotInput] = useState("");
  const [copilotAnswer, setCopilotAnswer] = useState(
    '"I noticed your walk crosses 4th & Howard after dusk. Would you like me to share your live ETA with Dr. Arjun Rao?"'
  );
  const [asking, setAsking] = useState(false);

  useEffect(() => {
    let mounted = true;
    Promise.all([
      guardxService.getRiskAssessment(),
      guardxService.getRoutes(),
      guardxService.getSafetyResources(),
      guardxService.getCheckIns(),
    ]).then(([riskRes, routeRes, resRes, chkRes]) => {
      if (!mounted) return;
      setRisk(riskRes.data);
      setRoutes(routeRes.data);
      setResources(resRes.data);
      setCheckIn(chkRes.data[0] || null);
      setLoading(false);
    });
    return () => {
      mounted = false;
    };
  }, []);

  if (loading || !risk) return <LoadingState label="Loading Personal Safety Overview..." />;

  const tone = scoreToTone(risk.score);
  const recommendedRoute = routes[0];

  const handleAsk = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!copilotInput.trim()) return;
    setAsking(true);
    const res = await guardxService.askCopilot(copilotInput, language);
    setCopilotAnswer(res.data.content);
    setCopilotInput("");
    setAsking(false);
  };

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Personal Safety Overview"
        subtitle="GuardX Live Ecosystem · Instant One-Tap SOS & India 112 Access"
        right={
          <>
            <a
              href="tel:112"
              className="inline-flex items-center gap-1.5 rounded-full bg-coral-red text-white px-3.5 py-1.5 text-label-sm font-label hover:opacity-90 transition-opacity"
            >
              <Icon name="call" className="text-[16px]" />
              Call 112
            </a>
            <Link
              href="/sos"
              className="inline-flex items-center gap-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low px-3 py-1.5 text-label-sm font-label hover:border-soft-lavender transition-colors"
            >
              <Icon name="emergency_share" className="text-[16px]" />
              SOS Console
            </Link>
          </>
        }
      />

      <DemoDisclaimerBanner />

      {/* Top Row: AI Safety Score + Live Safety Map (matches Stitch web overview) */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        <Card className="xl:col-span-4 flex flex-col justify-between gap-4">
          <div className="flex items-start justify-between gap-3">
            <div>
              <h2 className="font-title text-title-lg">AI Safety Score</h2>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant mt-0.5">
                {risk.updatedLabel} · {risk.confidencePercent}% confidence
              </p>
            </div>
            <span className={`font-mono text-[38px] leading-none font-bold tabular-nums ${tone.textClass}`}>
              {risk.score}
            </span>
          </div>

          <div className="w-full h-2.5 rounded-full bg-light-surface-container-high dark:bg-dark-surface-container-high overflow-hidden">
            <div className={`h-full rounded-full ${tone.barClass}`} style={{ width: `${risk.score}%` }} />
          </div>

          <div className="space-y-2.5">
            {risk.factors.slice(0, 3).map((f) => (
              <div key={f.id} className="flex items-center justify-between text-body-sm">
                <span className="text-light-on-surface-variant dark:text-dark-on-surface-variant">{f.label}</span>
                <span
                  className={
                    f.impact === "positive"
                      ? "font-label text-safe"
                      : f.impact === "caution"
                        ? "font-label text-caution"
                        : "font-label text-light-primary dark:text-electric-cyan"
                  }
                >
                  {f.status}
                </span>
              </div>
            ))}
          </div>

          <div className="pt-2 border-t border-light-outline-variant/60 dark:border-dark-outline-variant/60 flex items-center justify-between gap-2">
            <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant">
              AI provides decision support only and does not guarantee personal safety.
            </p>
            <Link href="/intelligence" className="text-label-sm font-label text-light-primary dark:text-electric-cyan whitespace-nowrap hover:underline">
              Details →
            </Link>
          </div>
        </Card>

        <Card className="xl:col-span-8 flex flex-col gap-3">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <Icon name="map" className="text-[20px] text-light-primary dark:text-electric-cyan" />
              <h2 className="font-title text-title-lg">Live Safety Map &amp; Safest Route</h2>
            </div>
            <span className="text-mono-sm font-mono text-teal-accent">4 Safe Zones · 2 Guardians</span>
          </div>

          <SafetyMapCanvas
            routes={routes.slice(0, 2)}
            selectedRouteId={recommendedRoute?.id}
            resources={resources}
            heightClass="h-[230px]"
            overlayBottom={
              recommendedRoute ? (
                <div className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest/95 dark:bg-dark-surface-container-low/95 backdrop-blur-md p-3 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                  <div>
                    <p className="font-title text-title-md">Recommended: {recommendedRoute.name}</p>
                    <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                      Safety Score {recommendedRoute.score}/100 · {recommendedRoute.durationMin} min walk · UCSF Urgent
                      Care on route
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={() => router.push("/journey")}
                    className="shrink-0 px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 transition-opacity"
                  >
                    Start Safe Route
                  </button>
                </div>
              ) : null
            }
          />
        </Card>
      </div>

      {/* Middle Row: Smart Check-In + GuardX Copilot */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        <Card className="xl:col-span-6 flex flex-col justify-between gap-4">
          <div className="flex items-start justify-between gap-3">
            <div>
              <h2 className="font-title text-title-lg">{checkIn?.title || "Smart Check-In · 8:00 PM"}</h2>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                Destination: {checkIn?.destination || "Residence"} · Grace period {checkIn?.graceMinutes || 10} min
              </p>
            </div>
            <StatusPill
              label={checkInConfirmed ? "Arrival Confirmed" : "Due in 24 min"}
              tone={checkInConfirmed ? "safe" : "caution"}
            />
          </div>

          <div className="grid grid-cols-3 gap-gutter-sm">
            <div className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container p-3">
              <p className="text-label-sm font-label text-teal-accent">1. Departed</p>
              <p className="font-mono text-mono-sm mt-1 tabular-nums">{checkIn?.departedAt || "7:36 PM"}</p>
            </div>
            <div className="rounded-md border border-electric-cyan/60 bg-electric-cyan/10 p-3">
              <p className="text-label-sm font-label text-light-primary dark:text-electric-cyan">2. Reminder</p>
              <p className="font-mono text-mono-sm mt-1 tabular-nums">{checkIn?.reminderAt || "8:00 PM"}</p>
            </div>
            <div className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container p-3">
              <p className="text-label-sm font-label text-light-on-surface-variant dark:text-dark-on-surface-variant">
                3. Escalation
              </p>
              <p className="font-mono text-mono-sm mt-1 tabular-nums">{checkIn?.escalationAt || "8:10 PM"}</p>
            </div>
          </div>

          <div className="flex flex-wrap items-center justify-between gap-2">
            <Link href="/check-in" className="text-label-sm font-label text-light-primary dark:text-electric-cyan hover:underline">
              Manage Check-Ins →
            </Link>
            <button
              type="button"
              onClick={() => {
                setCheckInConfirmed(true);
                showToast("Safe arrival confirmed (Demo state updated).");
              }}
              className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 transition-opacity"
            >
              {checkInConfirmed ? "Confirmed Safe ✓" : "Confirm Safe Arrival"}
            </button>
          </div>
        </Card>

        <Card className="xl:col-span-6 flex flex-col justify-between gap-4">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <Icon name="smart_toy" className="text-[20px] text-violet-accent" />
              <h2 className="font-title text-title-lg">GuardX Copilot</h2>
            </div>
            <div className="flex items-center gap-1 text-[11px] font-mono">
              {(["en", "hi", "te", "ur"] as LanguageCode[]).map((code) => (
                <button
                  key={code}
                  type="button"
                  onClick={() => setLanguage(code)}
                  className={`px-1.5 py-0.5 rounded uppercase transition-colors ${
                    language === code
                      ? "bg-violet-accent text-white"
                      : "text-light-on-surface-variant dark:text-dark-on-surface-variant hover:text-electric-cyan"
                  }`}
                >
                  {code}
                </button>
              ))}
            </div>
          </div>

          <div className="rounded-md bg-light-surface-container dark:bg-dark-surface-container border border-light-outline-variant/60 dark:border-dark-outline-variant/60 p-3 text-body-md">
            {copilotAnswer}
          </div>

          <form onSubmit={handleAsk} className="flex items-center gap-2">
            <input
              type="text"
              value={copilotInput}
              onChange={(e) => setCopilotInput(e.target.value)}
              placeholder="Ask GuardX Copilot about routes, alerts, or first aid..."
              className="flex-1 rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <button
              type="submit"
              disabled={asking}
              className="px-4 py-2 rounded-md bg-violet-accent text-white font-label text-label-md hover:opacity-90 disabled:opacity-60 transition-opacity"
            >
              {asking ? "..." : "Ask"}
            </button>
          </form>
        </Card>
      </div>

      {/* Bottom Ecosystem Quick Launch Grid */}
      <div>
        <h2 className="font-title text-title-md mb-gutter-sm">GuardX Ecosystem Modules</h2>
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-gutter-sm">
          {[
            { label: "Safety Circle", href: "/circle", icon: "groups", desc: "Trusted contacts" },
            { label: "Family Safety", href: "/family", icon: "family_restroom", desc: "Group telemetry" },
            { label: "Guardians", href: "/guardians", icon: "verified_user", desc: "Community hub" },
            { label: "Evidence Vault", href: "/evidence", icon: "lock", desc: "Encrypted records" },
            { label: "Medical & QR", href: "/medical", icon: "medical_information", desc: "Offline & card" },
            { label: "Responder Ops", href: "/responder", icon: "local_police", desc: "Dispatch queue" },
          ].map((tile) => (
            <Link
              key={tile.href}
              href={tile.href}
              className="rounded-lg border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest dark:bg-dark-surface-container-low p-3 hover:border-electric-cyan transition-colors group"
            >
              <Icon
                name={tile.icon}
                className="text-[22px] text-light-primary dark:text-electric-cyan mb-2 group-hover:scale-105 transition-transform"
              />
              <p className="font-label text-label-sm">{tile.label}</p>
              <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant mt-0.5">
                {tile.desc}
              </p>
            </Link>
          ))}
        </div>
      </div>
    </div>
  );
}
