"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Card, EmptyState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { apiRequest } from "@/lib/api-client";

interface WeatherAdvisory {
  available: boolean;
  source: string;
  temperature_c?: number;
  wind_speed_kmh?: number;
  precipitation_mm?: number;
  severity: string;
  advisory: string;
  fetched_at: string;
}

interface DisasterAlertRow {
  id: string;
  title: string;
  region: string;
  severity: string;
  summary: string;
  source: string;
  created_at: string;
}

export default function NotificationsDisasterAlertsPage() {
  const [weather, setWeather] = useState<WeatherAdvisory | null>(null);
  const [alerts, setAlerts] = useState<DisasterAlertRow[]>([]);
  const [loading, setLoading] = useState(true);

  const loadAll = useCallback(async () => {
    setLoading(true);
    try {
      const [w, a] = await Promise.all([
        apiRequest<WeatherAdvisory>("/alerts/weather", { skipAuth: true }),
        apiRequest<DisasterAlertRow[]>("/alerts", { skipAuth: true }),
      ]);
      setWeather(w);
      setAlerts(a);
    } catch {
      setAlerts([]);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  if (loading) return <LoadingState label="Checking live weather & disaster alerts..." />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Weather & Disaster Alerts"
        subtitle="Live Open-Meteo advisory check (no API key required) plus database disaster alerts"
        right={
          <button
            type="button"
            onClick={loadAll}
            className="px-3.5 py-2 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-electric-cyan"
          >
            Refresh
          </button>
        }
      />

      {weather ? (
        <Card className={`space-y-3 ${weather.severity === "warning" ? "border-caution" : "border-electric-cyan/40"}`}>
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div className="flex items-center gap-2">
              <Icon name="thunderstorm" className="text-[22px] text-electric-cyan" />
              <h2 className="font-title text-title-lg">Live Weather Safety Check</h2>
            </div>
            <StatusPill
              label={weather.available ? "LIVE · OPEN-METEO" : "SERVICE UNAVAILABLE"}
              tone={weather.available ? (weather.severity === "warning" ? "caution" : "safe") : "neutral"}
            />
          </div>
          <p className="text-body-md">{weather.advisory}</p>
          {weather.available ? (
            <div className="grid grid-cols-3 gap-3 text-body-sm font-mono">
              <div className="rounded-md bg-light-surface-container dark:bg-dark-surface-container p-2.5">
                Temp: {weather.temperature_c ?? "—"}°C
              </div>
              <div className="rounded-md bg-light-surface-container dark:bg-dark-surface-container p-2.5">
                Wind: {weather.wind_speed_kmh ?? "—"} km/h
              </div>
              <div className="rounded-md bg-light-surface-container dark:bg-dark-surface-container p-2.5">
                Rain: {weather.precipitation_mm ?? "—"} mm
              </div>
            </div>
          ) : null}
        </Card>
      ) : null}

      <div className="space-y-3">
        <h2 className="font-title text-title-lg">Regional Disaster Advisories ({alerts.length})</h2>
        {alerts.length === 0 ? (
          <EmptyState
            icon="notifications_none"
            title="No active regional disaster alerts"
            description="No active advisories are currently recorded in the GuardX database."
          />
        ) : (
          alerts.map((a) => (
            <Card key={a.id} className="space-y-2">
              <div className="flex items-center justify-between gap-2">
                <h3 className="font-title text-title-md">{a.title}</h3>
                <StatusPill label={a.severity.toUpperCase()} tone={a.severity === "critical" ? "emergency" : "caution"} />
              </div>
              <p className="text-body-sm">{a.summary}</p>
              <p className="text-[11px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                {a.region} · {a.source} · {new Date(a.created_at).toLocaleString()}
              </p>
            </Card>
          ))
        )}
      </div>
    </div>
  );
}
