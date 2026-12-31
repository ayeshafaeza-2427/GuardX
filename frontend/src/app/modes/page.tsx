"use client";

import React, { useState } from "react";
import { Card, DemoDisclaimerBanner, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import type { SafetyMode } from "@/types/guardx";

const MODES: Array<{
  id: SafetyMode;
  title: string;
  icon: string;
  desc: string;
  features: string[];
}> = [
  {
    id: "standard",
    title: "Standard Protection",
    icon: "shield",
    desc: "Balanced daily situational awareness with manual hold-for-SOS and evening check-ins.",
    features: ["2s Hold SOS", "Evening Check-In", "SafeRoute comparison"],
  },
  {
    id: "campus",
    title: "Campus Safety Mode",
    icon: "school",
    desc: "Optimized for university grounds with blue-light kiosk pins, shuttle corridors, and peer escorts.",
    features: ["Campus security pins", "Library late-return timers", "Peer Safety Circle"],
  },
  {
    id: "solo",
    title: "Solo Traveller Mode",
    icon: "luggage",
    desc: "Enhanced route deviation alerts, offline transit maps, and multi-language emergency phrases.",
    features: ["Offline city cache", "Local emergency numbers", "Check-in reminders"],
  },
  {
    id: "night",
    title: "Night Travel Mode",
    icon: "bedtime",
    desc: "Strongly prioritizes LED-lit boulevards, staffed transit hubs, and shorter check-in intervals.",
    features: ["Lit-corridor routing", "10-min auto check-in", "Discreet SOS quick-tile"],
  },
  {
    id: "elderly",
    title: "Elderly Safety Mode",
    icon: "elderly",
    desc: "Simplified high-contrast interface, larger SOS target, medication reminders, and family check-ins.",
    features: ["Oversized SOS button", "Family geofence alerts", "Medication notes on QR"],
  },
];

export default function SafetyModesWearablePage() {
  const { safetyMode, setSafetyMode, showToast } = useGuardX();
  const [wearableConnected, setWearableConnected] = useState(false);

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Specialized Safety Modes & Wearables"
        subtitle="Adapt GuardX protection profiles for campus, solo travel, night walks, or elderly care"
        right={<StatusPill label={`Active: ${safetyMode}`} tone="cyan" icon="shield_person" />}
      />

      <DemoDisclaimerBanner text="Safety modes and wearable pairing controls are Phase 1 interactive demonstrations." />

      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-gutter-lg">
        {MODES.map((m) => {
          const active = safetyMode === m.id;
          return (
            <Card
              key={m.id}
              className={`flex flex-col justify-between gap-4 ${active ? "border-electric-cyan bg-electric-cyan/5" : ""}`}
            >
              <div className="space-y-2.5">
                <div className="flex items-start justify-between">
                  <div className="w-11 h-11 rounded-lg bg-midnight-navy border border-electric-cyan/40 flex items-center justify-center">
                    <Icon name={m.icon} className="text-[24px] text-electric-cyan" />
                  </div>
                  {active ? <StatusPill label="Active" tone="safe" /> : null}
                </div>
                <h2 className="font-title text-title-lg">{m.title}</h2>
                <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">{m.desc}</p>
                <ul className="space-y-1 text-body-sm pt-1">
                  {m.features.map((f) => (
                    <li key={f} className="flex items-center gap-1.5">
                      <Icon name="check" className="text-[15px] text-teal-accent" />
                      {f}
                    </li>
                  ))}
                </ul>
              </div>
              <button
                type="button"
                onClick={() => {
                  setSafetyMode(m.id);
                  showToast(`${m.title} activated (demo state).`);
                }}
                className={`w-full py-2.5 rounded-md font-label text-label-sm transition-colors ${
                  active
                    ? "bg-safe text-white"
                    : "border border-light-outline-variant dark:border-dark-outline-variant hover:border-electric-cyan"
                }`}
              >
                {active ? "Mode Active" : `Enable ${m.title}`}
              </button>
            </Card>
          );
        })}

        {/* Wearable Integration Interface */}
        <Card className="flex flex-col justify-between gap-4 border-violet-accent/40">
          <div className="space-y-2.5">
            <div className="flex items-start justify-between">
              <div className="w-11 h-11 rounded-lg bg-violet-accent/20 border border-violet-accent/50 flex items-center justify-center">
                <Icon name="watch" className="text-[24px] text-violet-accent" />
              </div>
              <StatusPill label={wearableConnected ? "Paired (Demo)" : "Disconnected"} tone={wearableConnected ? "safe" : "neutral"} />
            </div>
            <h2 className="font-title text-title-lg">Wearable Companion</h2>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              Double-press side button on supported smartwatches to trigger discreet SOS, haptic check-ins, and GPS
              relay.
            </p>
            <div className="text-[12px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant space-y-1">
              <p>Device: GuardX Watch Band (Demo)</p>
              <p>Battery: {wearableConnected ? "76%" : "—"}</p>
            </div>
          </div>
          <button
            type="button"
            onClick={() => {
              setWearableConnected((v) => !v);
              showToast(`Wearable companion ${!wearableConnected ? "paired" : "disconnected"} (demo simulation).`);
            }}
            className="w-full py-2.5 rounded-md bg-violet-accent text-white font-label text-label-sm hover:opacity-90"
          >
            {wearableConnected ? "Disconnect Demo Watch" : "Pair Wearable (Demo)"}
          </button>
        </Card>
      </div>
    </div>
  );
}
