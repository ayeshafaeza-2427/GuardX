"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { apiRequest, ApiClientError } from "@/lib/api-client";
import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from "recharts";

interface AnalyticsResponse {
  source: string;
  days: number;
  summary: {
    total_reports: number;
    total_sos_events: number;
    total_checkins: number;
    total_journeys: number;
  };
  series: Array<{ date: string; reports: number; sos_events: number; checkins: number; journeys: number }>;
}

function AnalyticsContent() {
  const [days, setDays] = useState(14);
  const [data, setData] = useState<AnalyticsResponse | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const res = await apiRequest<AnalyticsResponse>(`/analytics/trend?days=${days}`);
      setData(res);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load safety analytics.");
    } finally {
      setLoading(false);
    }
  }, [days]);

  useEffect(() => {
    load();
  }, [load]);

  if (loading) return <LoadingState label="Aggregating safety analytics from database..." />;
  if (error || !data) return <ErrorState description={error || "Unavailable"} onRetry={load} />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Safety Analytics & Long-Term Trends"
        subtitle="Real database aggregation of community reports, SOS events, check-ins & journeys"
        right={
          <div className="flex items-center gap-2">
            <StatusPill label={data.source} tone="safe" />
            <select
              value={days}
              onChange={(e) => setDays(Number(e.target.value))}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low px-2.5 py-1.5 text-body-sm"
            >
              <option value={7}>Last 7 days</option>
              <option value={14}>Last 14 days</option>
              <option value={30}>Last 30 days</option>
              <option value={90}>Last 90 days</option>
            </select>
          </div>
        }
      />

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-gutter-lg">
        {[
          { label: "Community Reports", value: data.summary.total_reports, color: "text-caution" },
          { label: "Your SOS Events", value: data.summary.total_sos_events, color: "text-emergency" },
          { label: "Your Check-Ins", value: data.summary.total_checkins, color: "text-electric-cyan" },
          { label: "Your Journeys", value: data.summary.total_journeys, color: "text-teal-accent" },
        ].map((k) => (
          <Card key={k.label}>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">{k.label}</p>
            <p className={`font-mono text-[30px] font-bold mt-1 ${k.color}`}>{k.value}</p>
          </Card>
        ))}
      </div>

      <Card className="space-y-3">
        <h2 className="font-title text-title-lg">Activity Timeline ({data.days} Days)</h2>
        <div className="h-[300px] w-full">
          <ResponsiveContainer width="100%" height="100%">
            <BarChart data={data.series}>
              <CartesianGrid strokeDasharray="3 3" stroke="rgba(132,147,150,0.2)" />
              <XAxis dataKey="date" tick={{ fill: "#849396", fontSize: 11 }} />
              <YAxis allowDecimals={false} tick={{ fill: "#849396", fontSize: 11 }} />
              <Tooltip contentStyle={{ backgroundColor: "#151D1E", borderColor: "#3B494C", borderRadius: 10, color: "#DCE4E5" }} />
              <Legend />
              <Bar dataKey="reports" fill="#F59E0B" name="Reports" />
              <Bar dataKey="checkins" fill="#00E5FF" name="Check-Ins" />
              <Bar dataKey="journeys" fill="#14B8A6" name="Journeys" />
              <Bar dataKey="sos_events" fill="#DC2626" name="SOS" />
            </BarChart>
          </ResponsiveContainer>
        </div>
      </Card>
    </div>
  );
}

export default function SafetyAnalyticsPreparednessPage() {
  return (
    <AuthGate title="Sign in to view safety analytics" description="Personal safety trends aggregate your SOS, check-in, and journey records securely.">
      <AnalyticsContent />
    </AuthGate>
  );
}
