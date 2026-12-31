"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { useGuardX } from "@/hooks/use-guardx-context";
import {
  adminApi,
  type AdminGuardianRow,
  type AdminIncidentRow,
  type AdminStats,
  type AuditLogRow,
} from "@/services/phase3-api";
import { API_CONFIG, ApiClientError } from "@/lib/api-client";
import { guardxService } from "@/services/guardx-service";

function AdminContent() {
  const { user, showToast } = useGuardX();
  const [stats, setStats] = useState<AdminStats | null>(null);
  const [incidents, setIncidents] = useState<AdminIncidentRow[]>([]);
  const [guardians, setGuardians] = useState<AdminGuardianRow[]>([]);
  const [logs, setLogs] = useState<AuditLogRow[]>([]);
  const [health, setHealth] = useState<{ online: boolean; database_dialect?: string; postgis_enabled?: boolean; notification_provider?: string }>({ online: false });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadAll = useCallback(async () => {
    setLoading(true);
    setError(null);
    guardxService.checkBackendHealth().then(setHealth);
    if (user?.role !== "admin") {
      setError("Admin role required to view platform moderation, guardian verification, and audit logs.");
      setLoading(false);
      return;
    }
    try {
      const [s, i, g, l] = await Promise.all([
        adminApi.stats(),
        adminApi.moderation(),
        adminApi.guardians(),
        adminApi.auditLogs(),
      ]);
      setStats(s);
      setIncidents(i);
      setGuardians(g);
      setLogs(l);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load Admin Command Center.");
    } finally {
      setLoading(false);
    }
  }, [user?.role]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  if (loading) return <LoadingState label="Loading Admin Command Center..." />;
  if (error) return <ErrorState title="Admin Access Restricted" description={error} onRetry={loadAll} />;

  const handleModerate = async (id: string, st: "verified" | "resolved" | "flagged") => {
    await adminApi.moderateIncident(id, st);
    showToast(`Incident marked ${st}.`);
    loadAll();
  };

  const handleVerifyGuardian = async (id: string, kyc: "approved" | "rejected") => {
    await adminApi.verifyGuardian(id, kyc);
    showToast(`Guardian KYC marked ${kyc}.`);
    loadAll();
  };

  const handleDemoAction = async (action: "seed" | "reset") => {
    try {
      const res = await fetch(`${API_CONFIG.baseUrl}/demo/${action}`, { method: "POST" });
      if (res.ok) {
        showToast(action === "seed" ? "Synthetic demo scenario seeded (isolated)." : "Demo scenario reset cleanly.");
        loadAll();
      } else {
        showToast("Demo mode is restricted to development/demo environments.");
      }
    } catch {
      showToast("Backend unreachable for demo action.");
    }
  };

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Admin Command Center"
        subtitle="Role-based operational statistics, incident moderation, guardian KYC verification & audit logs"
        right={<StatusPill label={health.online ? `DB: ${health.database_dialect}` : "Backend Offline"} tone={health.online ? "safe" : "caution"} />}
      />

      <Card className="border-soft-lavender/40 bg-soft-lavender/5 flex flex-wrap items-center justify-between gap-3">
        <div>
          <p className="font-title text-title-md">Hackathon Demo Mode (Synthetic Data Only)</p>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            Seed or reset isolated synthetic accounts, journey, hazard report, check-in, and simulated SOS alert.
          </p>
        </div>
        <div className="flex gap-2">
          <button
            type="button"
            onClick={() => handleDemoAction("seed")}
            className="px-3.5 py-2 rounded-md bg-midnight-indigo text-white text-label-sm hover:opacity-90"
          >
            Seed Demo
          </button>
          <button
            type="button"
            onClick={() => handleDemoAction("reset")}
            className="px-3.5 py-2 rounded-md border border-coral-red/50 text-coral-red text-label-sm hover:bg-coral-red/10"
          >
            Reset Demo
          </button>
        </div>
      </Card>

      {stats ? (
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-gutter-lg">
          {[
            { label: "Total Users", value: stats.total_users, color: "text-electric-cyan" },
            { label: "Active SOS Events", value: stats.active_sos_events, color: "text-emergency" },
            { label: "Pending Reports", value: stats.pending_incidents, color: "text-caution" },
            { label: "Approved Guardians", value: `${stats.approved_guardians}/${stats.total_guardians}`, color: "text-teal-accent" },
          ].map((k) => (
            <Card key={k.label}>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">{k.label}</p>
              <p className={`font-mono text-[30px] font-bold tabular-nums mt-1 ${k.color}`}>{k.value}</p>
            </Card>
          ))}
        </div>
      ) : null}

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        {/* Incident Moderation */}
        <Card className="xl:col-span-7 space-y-3 overflow-x-auto">
          <h2 className="font-title text-title-lg">Incident Moderation Queue</h2>
          <table className="w-full text-left border-collapse min-w-[520px] text-body-sm">
            <thead>
              <tr className="border-b border-light-outline-variant dark:border-dark-outline-variant text-label-sm">
                <th className="py-2 pr-3">Title</th>
                <th className="py-2 pr-3">Category</th>
                <th className="py-2 pr-3">Status</th>
                <th className="py-2 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant/50 dark:divide-dark-outline-variant/50">
              {incidents.map((row) => (
                <tr key={row.id}>
                  <td className="py-2.5 pr-3 font-medium">{row.title}</td>
                  <td className="py-2.5 pr-3">{row.category}</td>
                  <td className="py-2.5 pr-3">
                    <StatusPill label={row.moderation_status} tone={row.moderation_status === "verified" ? "safe" : "caution"} />
                  </td>
                  <td className="py-2.5 text-right space-x-2">
                    <button type="button" onClick={() => handleModerate(row.id, "verified")} className="text-safe hover:underline font-label text-label-sm">
                      Verify
                    </button>
                    <button type="button" onClick={() => handleModerate(row.id, "resolved")} className="text-electric-cyan hover:underline font-label text-label-sm">
                      Resolve
                    </button>
                    <button type="button" onClick={() => handleModerate(row.id, "flagged")} className="text-emergency hover:underline font-label text-label-sm">
                      Flag
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>

        {/* Guardian KYC Verification */}
        <Card className="xl:col-span-5 space-y-3">
          <h2 className="font-title text-title-lg">Guardian Verification (KYC)</h2>
          <div className="divide-y divide-light-outline-variant/60 dark:divide-dark-outline-variant/60">
            {guardians.length === 0 ? (
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant py-3">
                No guardian applications submitted yet.
              </p>
            ) : (
              guardians.map((g) => (
                <div key={g.id} className="py-3 flex flex-wrap items-center justify-between gap-2 text-body-sm">
                  <div>
                    <p className="font-label">{g.full_name} ({g.badge_code})</p>
                    <p className="text-[12px] text-light-on-surface-variant dark:text-dark-on-surface-variant">{g.email}</p>
                  </div>
                  <div className="flex items-center gap-2">
                    <StatusPill label={g.kyc_status} tone={g.kyc_status === "approved" ? "safe" : g.kyc_status === "rejected" ? "emergency" : "caution"} />
                    <button type="button" onClick={() => handleVerifyGuardian(g.id, "approved")} className="text-safe font-label text-label-sm hover:underline">
                      Approve
                    </button>
                    <button type="button" onClick={() => handleVerifyGuardian(g.id, "rejected")} className="text-emergency font-label text-label-sm hover:underline">
                      Reject
                    </button>
                  </div>
                </div>
              ))
            )}
          </div>
        </Card>
      </div>

      {/* Audit Logs */}
      <Card className="space-y-3">
        <h2 className="font-title text-title-lg">Security Audit Logs (Latest {logs.length})</h2>
        <div className="max-h-[280px] overflow-y-auto divide-y divide-light-outline-variant/50 dark:divide-dark-outline-variant/50 text-body-sm font-mono">
          {logs.map((a) => (
            <div key={a.id} className="py-2 flex flex-wrap items-center justify-between gap-2">
              <span className="text-electric-cyan">{a.action}</span>
              <span className="text-light-on-surface-variant dark:text-dark-on-surface-variant">
                {a.resource_type} · {new Date(a.created_at).toLocaleString()}
              </span>
            </div>
          ))}
        </div>
      </Card>
    </div>
  );
}

export default function AdminCommandCenterPage() {
  return (
    <AuthGate title="Admin sign-in required" description="The Admin Command Center is strictly restricted to accounts with the admin role.">
      <AdminContent />
    </AuthGate>
  );
}
