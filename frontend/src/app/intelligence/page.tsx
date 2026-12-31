"use client";

import React, { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { Card, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import {
  intelligenceApi,
  type DigitalTwinProfile,
  type DynamicRiskResponse,
  type TwinTimelineItem,
} from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";
import { scoreToTone } from "@/lib/utils";
import { Bar, BarChart, Cell, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";

export default function AiRiskDigitalTwinPage() {
  const { isAuthenticated, showToast } = useGuardX();
  const [risk, setRisk] = useState<DynamicRiskResponse | null>(null);
  const [timeline, setTimeline] = useState<TwinTimelineItem[]>([]);
  const [selectedId, setSelectedId] = useState("now");
  const [twin, setTwin] = useState<DigitalTwinProfile | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Twin form
  const [consent, setConsent] = useState(false);
  const [commuteMode, setCommuteMode] = useState<DigitalTwinProfile["commute_mode"]>("walking");
  const [travelWindow, setTravelWindow] = useState<DigitalTwinProfile["typical_travel_window"]>("evening");
  const [soloFreq, setSoloFreq] = useState<DigitalTwinProfile["travel_solo_frequency"]>("often");
  const [readiness, setReadiness] = useState<DigitalTwinProfile["emergency_readiness_level"]>("moderate");
  const [homeZone, setHomeZone] = useState("");
  const [saving, setSaving] = useState(false);

  const loadAll = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [r, t] = await Promise.all([intelligenceApi.getRisk(), intelligenceApi.getTimeline()]);
      setRisk(r);
      setTimeline(t);
      setSelectedId(t[0]?.id || "now");
      if (isAuthenticated) {
        const dt = await intelligenceApi.getTwin();
        setTwin(dt);
        if (dt) {
          setConsent(dt.consent_granted);
          setCommuteMode(dt.commute_mode);
          setTravelWindow(dt.typical_travel_window);
          setSoloFreq(dt.travel_solo_frequency);
          setReadiness(dt.emergency_readiness_level);
          setHomeZone(dt.home_safe_zone_label || "");
        }
      }
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load AI Risk & Digital Twin.");
    } finally {
      setLoading(false);
    }
  }, [isAuthenticated]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const handleSaveTwin = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!consent) {
      showToast("Grant explicit consent before saving your Digital Twin.");
      return;
    }
    setSaving(true);
    try {
      const saved = await intelligenceApi.saveTwin({
        consent_granted: true,
        commute_mode: commuteMode,
        typical_travel_window: travelWindow,
        travel_solo_frequency: soloFreq,
        emergency_readiness_level: readiness,
        home_safe_zone_label: homeZone.trim() || null,
      });
      setTwin(saved);
      showToast("Safety Digital Twin saved & recommendations updated.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to save Digital Twin.");
    } finally {
      setSaving(false);
    }
  };

  const handleDeleteTwin = async () => {
    try {
      await intelligenceApi.deleteTwin();
      setTwin(null);
      setConsent(false);
      setHomeZone("");
      showToast("Safety Digital Twin data permanently deleted.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to delete Digital Twin.");
    }
  };

  if (loading) return <LoadingState label="Calculating dynamic AI Safety Score..." />;
  if (error || !risk) return <ErrorState description={error || "Unavailable"} onRetry={loadAll} />;

  const activeSnap = timeline.find((s) => s.id === selectedId) || timeline[0];
  const tone = scoreToTone(activeSnap?.score ?? risk.score);

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="AI Risk & Digital Twin"
        subtitle="Dynamic safety score calculated from available incident reports, time context & user history"
        right={<StatusPill label={`Mode: ${risk.data_mode}`} tone="violet" icon="psychology" />}
      />

      <div className="rounded-md border border-electric-cyan/30 bg-electric-cyan/5 px-3 py-2 text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant flex items-start gap-2">
        <Icon name="info" className="text-[16px] text-electric-cyan shrink-0 mt-0.5" />
        <span>
          {risk.disclaimer} Sources: <strong>{risk.data_sources.join(" · ")}</strong>
        </span>
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        {/* Dynamic Score & Timeline */}
        <Card className="xl:col-span-7 space-y-4">
          <div className="flex flex-wrap items-start justify-between gap-3">
            <div>
              <h2 className="font-title text-title-lg">Dynamic AI Safety Score</h2>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                Confidence: {risk.confidence_percent}% · {risk.nearby_incident_count} unresolved report(s) evaluated
              </p>
            </div>
            <div className="text-right">
              <span className={`font-mono text-[42px] leading-none font-bold tabular-nums ${tone.textClass}`}>
                {activeSnap?.score ?? risk.score}
              </span>
              <span className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">/100</span>
            </div>
          </div>

          <div className="flex flex-wrap gap-2">
            {timeline.map((snap) => (
              <button
                key={snap.id}
                type="button"
                onClick={() => setSelectedId(snap.id)}
                className={`px-3 py-2 rounded-md font-label text-label-sm border transition-colors ${
                  snap.id === activeSnap?.id
                    ? "bg-electric-cyan text-midnight-navy border-electric-cyan"
                    : "border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container hover:border-electric-cyan"
                }`}
              >
                {snap.time_label} ({snap.score})
              </button>
            ))}
          </div>

          <div className="h-[220px] w-full">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={timeline}>
                <XAxis dataKey="time_label" tick={{ fill: "#849396", fontSize: 11 }} axisLine={false} tickLine={false} />
                <YAxis domain={[0, 100]} tick={{ fill: "#849396", fontSize: 11 }} axisLine={false} tickLine={false} />
                <Tooltip
                  contentStyle={{ backgroundColor: "#151D1E", borderColor: "#3B494C", borderRadius: 10, color: "#DCE4E5" }}
                />
                <Bar dataKey="score" radius={[6, 6, 0, 0]}>
                  {timeline.map((entry) => (
                    <Cell
                      key={entry.id}
                      fill={entry.id === activeSnap?.id ? "#00E5FF" : entry.score >= 80 ? "#14B8A6" : "#F59E0B"}
                    />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>

          <div className="space-y-2.5">
            <h3 className="font-title text-title-md">Explainable Risk Factors</h3>
            {risk.factors.map((f) => (
              <div
                key={f.id}
                className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container p-3 space-y-1"
              >
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <span className="font-label text-label-md">{f.label}</span>
                  <div className="flex items-center gap-2">
                    <StatusPill label={f.source} tone={f.source === "real-db" ? "safe" : "neutral"} />
                    <StatusPill label={f.status} tone={f.impact === "positive" ? "safe" : f.impact === "high" ? "emergency" : "caution"} />
                  </div>
                </div>
                <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                  {f.explanation}
                </p>
              </div>
            ))}
          </div>
        </Card>

        {/* User-Consented Safety Digital Twin Profile */}
        <Card className="xl:col-span-5 space-y-4 h-fit">
          <h2 className="font-title text-title-lg">Safety Digital Twin Profile</h2>
          {!isAuthenticated ? (
            <div className="space-y-3 text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              <p>Sign in to create, update, or delete your consented personalized safety profile.</p>
              <Link href="/auth?next=/intelligence" className="inline-block px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm">
                Sign In to Configure
              </Link>
            </div>
          ) : (
            <>
              <form onSubmit={handleSaveTwin} className="space-y-3">
                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block text-label-sm font-label mb-1">Commute Mode</label>
                    <select
                      value={commuteMode}
                      onChange={(e) => setCommuteMode(e.target.value as DigitalTwinProfile["commute_mode"])}
                      className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                    >
                      <option value="walking">Walking</option>
                      <option value="transit">Transit</option>
                      <option value="driving">Driving</option>
                      <option value="cycling">Cycling</option>
                      <option value="mixed">Mixed</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-label-sm font-label mb-1">Travel Window</label>
                    <select
                      value={travelWindow}
                      onChange={(e) => setTravelWindow(e.target.value as DigitalTwinProfile["typical_travel_window"])}
                      className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                    >
                      <option value="morning">Morning</option>
                      <option value="afternoon">Afternoon</option>
                      <option value="evening">Evening</option>
                      <option value="late_night">Late Night</option>
                      <option value="variable">Variable</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-label-sm font-label mb-1">Solo Frequency</label>
                    <select
                      value={soloFreq}
                      onChange={(e) => setSoloFreq(e.target.value as DigitalTwinProfile["travel_solo_frequency"])}
                      className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                    >
                      <option value="rarely">Rarely</option>
                      <option value="sometimes">Sometimes</option>
                      <option value="often">Often</option>
                      <option value="daily">Daily</option>
                    </select>
                  </div>
                  <div>
                    <label className="block text-label-sm font-label mb-1">Readiness</label>
                    <select
                      value={readiness}
                      onChange={(e) => setReadiness(e.target.value as DigitalTwinProfile["emergency_readiness_level"])}
                      className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                    >
                      <option value="basic">Basic</option>
                      <option value="moderate">Moderate</option>
                      <option value="high">High</option>
                    </select>
                  </div>
                </div>
                <div>
                  <label className="block text-label-sm font-label mb-1">Home Safe Zone Label (optional)</label>
                  <input
                    type="text"
                    value={homeZone}
                    onChange={(e) => setHomeZone(e.target.value)}
                    placeholder="e.g., Residence Corridor"
                    className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                  />
                </div>
                <label className="flex items-start gap-2 text-body-sm cursor-pointer">
                  <input
                    type="checkbox"
                    checked={consent}
                    onChange={(e) => setConsent(e.target.checked)}
                    className="mt-0.5 accent-[#00E5FF]"
                  />
                  <span>I explicitly consent to storing my Digital Twin preferences (deletable anytime).</span>
                </label>
                <div className="flex gap-2">
                  <button
                    type="submit"
                    disabled={saving}
                    className="flex-1 py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm hover:opacity-90 disabled:opacity-60"
                  >
                    {saving ? "Saving..." : twin ? "Update Digital Twin" : "Save Digital Twin"}
                  </button>
                  {twin ? (
                    <button
                      type="button"
                      onClick={handleDeleteTwin}
                      className="px-4 py-2.5 rounded-md border border-emergency/50 text-emergency font-label text-label-sm hover:bg-emergency/10"
                    >
                      Delete Data
                    </button>
                  ) : null}
                </div>
              </form>

              {twin && twin.recommendations.length > 0 ? (
                <div className="pt-3 border-t border-light-outline-variant/60 dark:border-dark-outline-variant/60 space-y-2">
                  <h3 className="font-title text-title-md">Personalized Preparedness Recommendations</h3>
                  <ul className="space-y-1.5 text-body-sm">
                    {twin.recommendations.map((rec, i) => (
                      <li key={i} className="flex items-start gap-2">
                        <Icon name="check_circle" className="text-[16px] text-teal-accent mt-0.5 shrink-0" />
                        <span>{rec}</span>
                      </li>
                    ))}
                  </ul>
                </div>
              ) : null}
            </>
          )}
        </Card>
      </div>
    </div>
  );
}
