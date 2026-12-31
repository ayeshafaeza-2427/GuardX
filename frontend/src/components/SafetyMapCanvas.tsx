"use client";

import React, { useState } from "react";
import type { RouteOption, SafetyResource } from "@/types/guardx";
import { Icon } from "@/components/Icon";
import { cn } from "@/lib/utils";

interface SafetyMapCanvasProps {
  routes?: RouteOption[];
  selectedRouteId?: string;
  onSelectRoute?: (id: string) => void;
  resources?: SafetyResource[];
  showHeatmap?: boolean;
  showGuardians?: boolean;
  showSafeZones?: boolean;
  showIncidents?: boolean;
  heightClass?: string;
  overlayBottom?: React.ReactNode;
  overlayTopRight?: React.ReactNode;
  activeSosPoint?: boolean;
}

export function SafetyMapCanvas({
  routes = [],
  selectedRouteId,
  onSelectRoute,
  resources = [],
  showHeatmap = true,
  showGuardians = true,
  showSafeZones = true,
  showIncidents = true,
  heightClass = "h-[280px]",
  overlayBottom,
  overlayTopRight,
  activeSosPoint = false,
}: SafetyMapCanvasProps) {
  const [selectedResource, setSelectedResource] = useState<SafetyResource | null>(null);

  const visibleResources = resources.filter((r) => {
    if (r.type === "guardian") return showGuardians;
    return showSafeZones;
  });

  const resourceIcon: Record<SafetyResource["type"], string> = {
    hospital: "local_hospital",
    police: "local_police",
    transit: "train",
    shelter: "shield",
    guardian: "verified_user",
  };

  const resourceColor: Record<SafetyResource["type"], string> = {
    hospital: "#10B981",
    police: "#00E5FF",
    transit: "#14B8A6",
    shelter: "#7C3AED",
    guardian: "#00E5FF",
  };

  return (
    <div
      className={cn(
        "relative w-full rounded-lg overflow-hidden border border-light-outline-variant dark:border-dark-outline-variant gx-map-grid",
        heightClass
      )}
    >
      {/* Top right overlay controls */}
      {overlayTopRight ? <div className="absolute top-3 right-3 z-20">{overlayTopRight}</div> : null}

      {/* Map SVG Layer */}
      <svg className="absolute inset-0 w-full h-full" viewBox="0 0 100 100" preserveAspectRatio="none">
        {/* Risk Heatmap zone */}
        {showHeatmap ? (
          <g>
            <circle cx="50" cy="52" r="14" fill="#F59E0B" fillOpacity="0.16" />
            <circle cx="50" cy="52" r="8" fill="#F59E0B" fillOpacity="0.18" />
          </g>
        ) : null}

        {/* Incident caution zone */}
        {showIncidents ? (
          <g>
            <circle cx="48" cy="49" r="2.2" fill="#F59E0B" />
            <circle cx="48" cy="49" r="5" fill="#F59E0B" fillOpacity="0.22" />
          </g>
        ) : null}

        {/* Route polylines */}
        {routes.map((rt) => {
          const isSelected = !selectedRouteId || rt.id === selectedRouteId;
          const pts = rt.pathPoints.map((p) => `${p.x},${p.y}`).join(" ");
          return (
            <polyline
              key={rt.id}
              points={pts}
              fill="none"
              stroke={rt.strokeColor}
              strokeWidth={isSelected ? 1.5 : 0.75}
              strokeOpacity={isSelected ? 0.95 : 0.35}
              strokeDasharray={rt.dashed ? "2 1.5" : undefined}
              strokeLinecap="round"
              strokeLinejoin="round"
              className="cursor-pointer transition-opacity"
              onClick={() => onSelectRoute?.(rt.id)}
            />
          );
        })}

        {/* Origin & destination markers */}
        {routes.length > 0 ? (
          <>
            <circle cx="10" cy="82" r="2" fill="#00E5FF" />
            <circle cx="10" cy="82" r="4" fill="#00E5FF" fillOpacity="0.25" />
            <circle cx="86" cy="58" r="2" fill="#10B981" />
            <circle cx="86" cy="58" r="4" fill="#10B981" fillOpacity="0.25" />
          </>
        ) : null}

        {/* Active SOS beacon */}
        {activeSosPoint ? (
          <>
            <circle cx="42" cy="58" r="10" fill="#DC2626" fillOpacity="0.22" />
            <circle cx="42" cy="58" r="3" fill="#DC2626" />
            <line x1="42" y1="58" x2="68" y2="32" stroke="#00E5FF" strokeWidth="0.9" strokeDasharray="1.8 1.4" />
            <circle cx="68" cy="32" r="2.2" fill="#00E5FF" />
          </>
        ) : null}
      </svg>

      {/* Interactive HTML resource pins */}
      {visibleResources.map((res) => (
        <button
          key={res.id}
          type="button"
          onClick={() => setSelectedResource((curr) => (curr?.id === res.id ? null : res))}
          style={{ left: `${res.x}%`, top: `${res.y}%` }}
          title={res.name}
          className="absolute -translate-x-1/2 -translate-y-1/2 z-10 w-7 h-7 rounded-full border border-white/30 bg-midnight-navy/90 flex items-center justify-center hover:scale-110 transition-transform"
        >
          <span
            className="material-symbols-outlined text-[15px]"
            style={{ color: resourceColor[res.type] }}
            aria-hidden="true"
          >
            {resourceIcon[res.type]}
          </span>
        </button>
      ))}

      {/* Selected resource popover */}
      {selectedResource ? (
        <div className="absolute top-3 left-3 z-20 max-w-[220px] rounded-md border border-electric-cyan/40 bg-light-surface-container-lowest/95 dark:bg-dark-surface-container-low/95 backdrop-blur-md p-2.5 shadow-lg">
          <div className="flex items-start justify-between gap-2">
            <div>
              <p className="font-label text-label-sm text-light-on-surface dark:text-dark-on-surface">
                {selectedResource.name}
              </p>
              <p className="text-[11px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant mt-0.5">
                {selectedResource.distanceMeters}m away · {selectedResource.open24x7 ? "24/7 Open" : "On Duty"}
              </p>
            </div>
            <button
              type="button"
              onClick={() => setSelectedResource(null)}
              className="text-light-on-surface-variant dark:text-dark-on-surface-variant hover:text-electric-cyan"
              aria-label="Close pin details"
            >
              <Icon name="close" className="text-[14px]" />
            </button>
          </div>
        </div>
      ) : null}

      {/* Demo map badge */}
      <div className="absolute top-3 left-3 z-10 pointer-events-none">
        {!selectedResource ? (
          <span className="inline-flex items-center gap-1 rounded-full bg-midnight-navy/80 border border-electric-cyan/30 px-2 py-0.5 text-[10px] font-mono text-electric-cyan backdrop-blur-md">
            DEMO MAP · PHASE 1
          </span>
        ) : null}
      </div>

      {/* Bottom overlay slot */}
      {overlayBottom ? <div className="absolute bottom-3 inset-x-3 z-20">{overlayBottom}</div> : null}
    </div>
  );
}
