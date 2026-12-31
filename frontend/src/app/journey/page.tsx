"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Card, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { SafetyMapCanvas } from "@/components/SafetyMapCanvas";
import { Icon } from "@/components/Icon";
import { intelligenceApi, type SafeRouteComparison } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";
import { scoreToTone } from "@/lib/utils";
import type { RouteOption } from "@/types/guardx";

export default function JourneyPlannerPage() {
  const [comparison, setComparison] = useState<SafeRouteComparison | null>(null);
  const [selectedId, setSelectedId] = useState<string>("");
  const [originLabel, setOriginLabel] = useState("Howard St, SoMa");
  const [destLabel, setDestLabel] = useState("Powell Transit Hub");
  const [originLat, setOriginLat] = useState(37.7749);
  const [originLng, setOriginLng] = useState(-122.4194);
  const [destLat, setDestLat] = useState(37.7844);
  const [destLng, setDestLng] = useState(-122.4079);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const runCompare = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await intelligenceApi.compareRoutes({
        origin_label: originLabel,
        destination_label: destLabel,
        origin_lat: originLat,
        origin_lng: originLng,
        dest_lat: destLat,
        dest_lng: destLng,
      });
      setComparison(res);
      setSelectedId(res.routes[0]?.id || "");
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to compare routes.");
    } finally {
      setLoading(false);
    }
  }, [originLabel, destLabel, originLat, originLng, destLat, destLng]);

  useEffect(() => {
    runCompare();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  if (loading) return <LoadingState label="Evaluating SafeRoute corridors against safety reports..." />;
  if (error || !comparison) return <ErrorState description={error || "Route error"} onRetry={runCompare} />;

  const selected = comparison.routes.find((r) => r.id === selectedId) || comparison.routes[0];

  // Map waypoints onto 0..100 SVG canvas
  const mapRoutes: RouteOption[] = comparison.routes.map((rt, idx) => ({
    id: rt.id,
    name: rt.name,
    badge: rt.badge,
    mode: rt.mode as RouteOption["mode"],
    score: rt.estimated_safety_score,
    durationMin: rt.duration_min,
    distanceKm: rt.distance_km,
    safeZones: 0,
    riskLabel: rt.risk_level,
    description: rt.description,
    highlights: [],
    strokeColor: rt.stroke_color,
    dashed: rt.dashed,
    pathPoints:
      idx === 0
        ? [
            { x: 12, y: 80 },
            { x: 35, y: 26 },
            { x: 86, y: 32 },
          ]
        : idx === 1
          ? [
              { x: 12, y: 80 },
              { x: 52, y: 66 },
              { x: 86, y: 32 },
            ]
          : [
              { x: 12, y: 80 },
              { x: 86, y: 32 },
            ],
  }));

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="SafeRoute Planner"
        subtitle={`${comparison.origin_label} → ${comparison.destination_label} · ${comparison.geocoded_incidents_evaluated} geocoded report(s) evaluated`}
        right={<StatusPill label="ESTIMATED ONLY" tone="caution" icon="warning" />}
      />

      <div className="rounded-md border border-caution/40 bg-caution-container/20 px-3 py-2 text-body-sm flex items-start gap-2">
        <Icon name="info" className="text-[16px] text-caution shrink-0 mt-0.5" />
        <span>
          <strong>{comparison.disclaimer}</strong> Data source: <span className="font-mono">{comparison.data_source}</span>
        </span>
      </div>

      <Card>
        <div className="grid grid-cols-1 md:grid-cols-6 gap-2.5 items-end">
          <div className="md:col-span-2">
            <label className="block text-label-sm font-label mb-1">Origin Label</label>
            <input value={originLabel} onChange={(e) => setOriginLabel(e.target.value)} className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm" />
          </div>
          <div>
            <label className="block text-label-sm font-label mb-1">Origin Lat</label>
            <input type="number" step="0.0001" value={originLat} onChange={(e) => setOriginLat(Number(e.target.value))} className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-2 py-2 font-mono text-body-sm" />
          </div>
          <div>
            <label className="block text-label-sm font-label mb-1">Origin Lng</label>
            <input type="number" step="0.0001" value={originLng} onChange={(e) => setOriginLng(Number(e.target.value))} className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-2 py-2 font-mono text-body-sm" />
          </div>
          <div className="md:col-span-2">
            <label className="block text-label-sm font-label mb-1">Destination Label</label>
            <input value={destLabel} onChange={(e) => setDestLabel(e.target.value)} className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm" />
          </div>
          <div>
            <label className="block text-label-sm font-label mb-1">Dest Lat</label>
            <input type="number" step="0.0001" value={destLat} onChange={(e) => setDestLat(Number(e.target.value))} className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-2 py-2 font-mono text-body-sm" />
          </div>
          <div>
            <label className="block text-label-sm font-label mb-1">Dest Lng</label>
            <input type="number" step="0.0001" value={destLng} onChange={(e) => setDestLng(Number(e.target.value))} className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-2 py-2 font-mono text-body-sm" />
          </div>
          <div className="md:col-span-4">
            <button type="button" onClick={runCompare} className="w-full py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm">
              Compare Estimated Safe Routes
            </button>
          </div>
        </div>
      </Card>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        <Card className="xl:col-span-5 space-y-3">
          <h2 className="font-title text-title-lg">Alternative Corridors</h2>
          {comparison.routes.map((rt) => {
            const active = rt.id === selected.id;
            const tone = scoreToTone(rt.estimated_safety_score);
            return (
              <button
                key={rt.id}
                type="button"
                onClick={() => setSelectedId(rt.id)}
                className={`w-full text-left rounded-lg border p-3.5 space-y-1 transition-colors ${
                  active ? "border-electric-cyan bg-electric-cyan/10" : "border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container"
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <p className="font-title text-title-md">{rt.name}</p>
                    {rt.badge ? <span className="text-[11px] font-label text-teal-accent">{rt.badge}</span> : null}
                  </div>
                  <div className="text-right">
                    <span className={`font-mono text-title-lg font-bold tabular-nums ${tone.textClass}`}>
                      {rt.estimated_safety_score}/100
                    </span>
                    <p className="text-[11px] font-mono">{rt.duration_min} min · {rt.distance_km} km</p>
                  </div>
                </div>
                <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                  {rt.risk_level} · {rt.nearby_hazards_count} report(s) within 800m
                </p>
              </button>
            );
          })}
        </Card>

        <div className="xl:col-span-7">
          <SafetyMapCanvas
            routes={mapRoutes}
            selectedRouteId={selected.id}
            onSelectRoute={setSelectedId}
            heightClass="h-[420px]"
            overlayBottom={
              <div className="rounded-md bg-midnight-navy/90 border border-electric-cyan/30 p-3 text-body-sm text-white">
                <p className="font-label">{selected.name} — {selected.risk_level} (Estimated)</p>
                <p className="text-[12px] text-dark-on-surface-variant mt-0.5">{selected.description}</p>
              </div>
            }
          />
        </div>
      </div>
    </div>
  );
}
