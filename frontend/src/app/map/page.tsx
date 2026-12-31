"use client";

import React, { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { Card, DemoDisclaimerBanner, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { SafetyMapCanvas } from "@/components/SafetyMapCanvas";
import { Icon } from "@/components/Icon";
import { guardxService } from "@/services/guardx-service";
import type { RouteOption, SafetyResource } from "@/types/guardx";
import { scoreToTone } from "@/lib/utils";

export default function IntelligentSafetyMapPage() {
  const router = useRouter();
  const [routes, setRoutes] = useState<RouteOption[]>([]);
  const [resources, setResources] = useState<SafetyResource[]>([]);
  const [selectedId, setSelectedId] = useState<string>("rt-safest");
  const [showHeatmap, setShowHeatmap] = useState(true);
  const [showSafeZones, setShowSafeZones] = useState(true);
  const [showGuardians, setShowGuardians] = useState(true);
  const [showIncidents, setShowIncidents] = useState(true);
  const [layersOpen, setLayersOpen] = useState(false);

  useEffect(() => {
    Promise.all([guardxService.getRoutes(), guardxService.getSafetyResources()]).then(([rt, res]) => {
      setRoutes(rt.data);
      setResources(res.data);
      setSelectedId(rt.data[0]?.id || "rt-safest");
    });
  }, []);

  if (routes.length === 0) return <LoadingState label="Loading Intelligent Safety Map..." />;
  const compared = routes.filter((r) => ["safest", "balanced", "fastest"].includes(r.mode));
  const activeRoute = routes.find((r) => r.id === selectedId) || routes[0];

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Intelligent Safety Map & Routes"
        subtitle="Compare well-lit routes, inspect safe zones, and toggle risk heatmap layers"
        right={
          <button
            type="button"
            onClick={() => setLayersOpen((v) => !v)}
            className="inline-flex items-center gap-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low px-3 py-2 text-label-sm font-label hover:border-electric-cyan"
          >
            <Icon name="layers" className="text-[18px] text-electric-cyan" />
            Map Layers
          </button>
        }
      />

      <DemoDisclaimerBanner text="Demonstration map & routes. Map layers reflect mock Phase 1 data; never guarantee a route or location is safe." />

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        <div className="xl:col-span-8">
          <SafetyMapCanvas
            routes={compared}
            selectedRouteId={activeRoute.id}
            onSelectRoute={setSelectedId}
            resources={resources}
            showHeatmap={showHeatmap}
            showSafeZones={showSafeZones}
            showGuardians={showGuardians}
            showIncidents={showIncidents}
            heightClass="h-[460px]"
            overlayTopRight={
              layersOpen ? (
                <div className="w-48 rounded-lg border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest/95 dark:bg-dark-surface-container-low/95 backdrop-blur-md p-3 space-y-2 shadow-xl">
                  <p className="font-label text-label-sm">Toggle Layers</p>
                  {[
                    { label: "Risk Heatmap", val: showHeatmap, set: setShowHeatmap },
                    { label: "Safe Zones", val: showSafeZones, set: setShowSafeZones },
                    { label: "Guardians", val: showGuardians, set: setShowGuardians },
                    { label: "Incident Markers", val: showIncidents, set: setShowIncidents },
                  ].map((item) => (
                    <label key={item.label} className="flex items-center justify-between text-body-sm cursor-pointer">
                      <span>{item.label}</span>
                      <input
                        type="checkbox"
                        checked={item.val}
                        onChange={(e) => item.set(e.target.checked)}
                        className="accent-[#00E5FF]"
                      />
                    </label>
                  ))}
                </div>
              ) : null
            }
            overlayBottom={
              <div className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest/95 dark:bg-dark-surface-container-low/95 backdrop-blur-md p-3 flex flex-wrap items-center justify-between gap-2">
                <div className="flex flex-wrap gap-2">
                  {activeRoute.highlights.map((h) => (
                    <StatusPill key={h} label={h} tone="cyan" />
                  ))}
                </div>
                <span className="font-mono text-mono-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                  {activeRoute.distanceKm} km · {activeRoute.durationMin} min
                </span>
              </div>
            }
          />
        </div>

        {/* Route Comparison Column */}
        <Card className="xl:col-span-4 flex flex-col justify-between gap-4">
          <div className="space-y-3">
            <h2 className="font-title text-title-lg">Compare Routes</h2>
            {compared.map((rt) => {
              const isSelected = rt.id === activeRoute.id;
              const tone = scoreToTone(rt.score);
              return (
                <button
                  key={rt.id}
                  type="button"
                  onClick={() => setSelectedId(rt.id)}
                  className={`w-full text-left rounded-lg border p-3.5 transition-colors ${
                    isSelected
                      ? "border-electric-cyan bg-electric-cyan/10"
                      : "border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container hover:border-electric-cyan/50"
                  }`}
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="font-title text-title-md">{rt.name}</p>
                      {rt.badge ? <span className="text-[11px] font-label text-teal-accent">{rt.badge}</span> : null}
                    </div>
                    <div className="text-right">
                      <p className={`font-mono text-title-lg font-bold tabular-nums ${tone.textClass}`}>{rt.score}/100</p>
                      <p className="text-[11px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                        {rt.durationMin} min
                      </p>
                    </div>
                  </div>
                  <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant mt-1.5">
                    {rt.description}
                  </p>
                </button>
              );
            })}
          </div>

          <button
            type="button"
            onClick={() => router.push("/journey")}
            className="w-full py-3 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-lg hover:opacity-90 transition-opacity inline-flex items-center justify-center gap-2"
          >
            <Icon name="navigation" className="text-[18px]" />
            Start Live Safe Journey
          </button>
        </Card>
      </div>

      {/* Nearby Resources Table */}
      <Card className="space-y-3">
        <h2 className="font-title text-title-md">Nearby Safety Resources</h2>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-3">
          {resources.map((res) => (
            <div
              key={res.id}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container dark:bg-dark-surface-container p-3"
            >
              <p className="font-label text-label-sm">{res.name}</p>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant capitalize">
                {res.type} · {res.distanceMeters}m
              </p>
              <p className="text-[11px] font-mono text-safe mt-1">{res.open24x7 ? "24/7 Open" : "Available Now"}</p>
            </div>
          ))}
        </div>
      </Card>
    </div>
  );
}
