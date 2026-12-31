"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { useGuardX } from "@/hooks/use-guardx-context";
import { adminApi, type ResponderQueueRow } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";

function ResponderContent() {
  const { user, showToast } = useGuardX();
  const [queue, setQueue] = useState<ResponderQueueRow[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadQueue = useCallback(async () => {
    setLoading(true);
    setError(null);
    if (user?.role !== "responder" && user?.role !== "admin") {
      setError("Responder or Admin role required to access the dispatch queue.");
      setLoading(false);
      return;
    }
    try {
      const list = await adminApi.responderQueue();
      setQueue(list);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load responder queue.");
    } finally {
      setLoading(false);
    }
  }, [user?.role]);

  useEffect(() => {
    loadQueue();
  }, [loadQueue]);

  if (loading) return <LoadingState label="Loading Responder Operations Center..." />;
  if (error) return <ErrorState title="Responder Access Restricted" description={error} onRetry={loadQueue} />;

  const handleAssign = async (eventId: string) => {
    await adminApi.assignUnit(eventId, "UNIT-GX-04", 300);
    showToast("Internal unit assigned (no municipal 911/EMS dispatch performed).");
    loadQueue();
  };

  const handleResolve = async (eventId: string) => {
    await adminApi.resolveEvent(eventId);
    showToast("Incident marked resolved.");
    loadQueue();
  };

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Emergency Responder Operations Center"
        subtitle="Role-based internal coordination queue (does NOT dispatch municipal 911/EMS)"
        right={<StatusPill label={`${queue.filter((q) => q.status === "active").length} Active`} tone="emergency" />}
      />

      {queue.length === 0 ? (
        <EmptyState
          icon="local_police"
          title="Incident queue is clear"
          description="Activated SOS incidents will appear here in real time for authorized responders."
        />
      ) : (
        <div className="space-y-3">
          {queue.map((item) => (
            <Card key={item.id} className={`space-y-3 ${item.status === "active" ? "border-emergency/60" : ""}`}>
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <h2 className="font-title text-title-md">
                    {item.subject_name} · {item.location_label}
                  </h2>
                  <p className="text-[12px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                    {item.id.slice(0, 8)} · {item.mode} · {new Date(item.created_at).toLocaleString()}
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  {item.is_simulated ? <StatusPill label="SIMULATED" tone="caution" /> : null}
                  <StatusPill label={item.status.toUpperCase()} tone={item.status === "active" ? "emergency" : "safe"} />
                </div>
              </div>
              {item.assigned_unit ? (
                <p className="text-body-sm font-mono text-teal-accent">Assigned internally: {item.assigned_unit}</p>
              ) : null}
              <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant">{item.notice}</p>
              {item.status === "active" ? (
                <div className="flex gap-2">
                  <button type="button" onClick={() => handleAssign(item.id)} className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm">
                    Assign Unit GX-04
                  </button>
                  <button type="button" onClick={() => handleResolve(item.id)} className="px-4 py-2 rounded-md border border-safe/50 text-safe font-label text-label-sm">
                    Mark Resolved
                  </button>
                </div>
              ) : null}
            </Card>
          ))}
        </div>
      )}
    </div>
  );
}

export default function ResponderOperationsPage() {
  return (
    <AuthGate title="Responder sign-in required" description="Only authorized responder or admin accounts may access the internal operations queue.">
      <ResponderContent />
    </AuthGate>
  );
}
