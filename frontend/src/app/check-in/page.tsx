"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { checkInsApi, type CheckInRecord } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";

function CheckInContent() {
  const { showToast } = useGuardX();
  const [items, setItems] = useState<CheckInRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [title, setTitle] = useState("");
  const [destination, setDestination] = useState("");
  const [reminderAt, setReminderAt] = useState(() => {
    const dt = new Date(Date.now() + 30 * 60000);
    return dt.toISOString().slice(0, 16);
  });
  const [graceMinutes, setGraceMinutes] = useState(10);
  const [saving, setSaving] = useState(false);

  const loadItems = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const list = await checkInsApi.list();
      setItems(list);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load check-ins.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadItems();
  }, [loadItems]);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !destination.trim()) {
      showToast("Enter a check-in title and destination.");
      return;
    }
    setSaving(true);
    try {
      const created = await checkInsApi.create({
        title: title.trim(),
        destination: destination.trim(),
        reminder_at: new Date(reminderAt).toISOString(),
        grace_minutes: graceMinutes,
      });
      setItems((prev) => [created, ...prev]);
      setTitle("");
      setDestination("");
      showToast("Scheduled safety check-in saved.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to create check-in.");
    } finally {
      setSaving(false);
    }
  };

  const handleConfirm = async (id: string) => {
    const upd = await checkInsApi.confirm(id);
    setItems((prev) => prev.map((c) => (c.id === id ? upd : c)));
    showToast("Safe arrival confirmed.");
  };

  const handleExtend = async (id: string) => {
    const upd = await checkInsApi.extend(id, 10);
    setItems((prev) => prev.map((c) => (c.id === id ? upd : c)));
    showToast("Grace period extended +10 min.");
  };

  const handleEvaluateOverdue = async () => {
    const res = await checkInsApi.evaluateOverdue(true);
    showToast(`Evaluated ${res.evaluated} check-in(s): ${res.escalated_count} escalated (simulated notification).`);
    loadItems();
  };

  const handleDelete = async (id: string) => {
    await checkInsApi.remove(id);
    setItems((prev) => prev.filter((c) => c.id !== id));
    showToast("Check-in deleted.");
  };

  if (loading) return <LoadingState label="Loading Smart Safety Check-Ins..." />;
  if (error) return <ErrorState description={error} onRetry={loadItems} />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Smart Safety Check-In"
        subtitle="Scheduled arrival checks with missed-check-in detection and trusted-contact escalation"
        right={
          <button
            type="button"
            onClick={handleEvaluateOverdue}
            className="px-3.5 py-2 rounded-md border border-caution/50 text-caution font-label text-label-sm hover:bg-caution/10"
          >
            Check Overdue &amp; Escalate (Simulated)
          </button>
        }
      />

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-gutter-lg">
        <Card className="lg:col-span-5 space-y-4 h-fit">
          <h2 className="font-title text-title-lg">Schedule Check-In</h2>
          <form onSubmit={handleCreate} className="space-y-3">
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="e.g., Evening Walk Home"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <input
              type="text"
              value={destination}
              onChange={(e) => setDestination(e.target.value)}
              placeholder="Destination"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-label-sm font-label mb-1">Reminder Date/Time</label>
                <input
                  type="datetime-local"
                  value={reminderAt}
                  onChange={(e) => setReminderAt(e.target.value)}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
              <div>
                <label className="block text-label-sm font-label mb-1">Grace (min)</label>
                <input
                  type="number"
                  min={1}
                  max={120}
                  value={graceMinutes}
                  onChange={(e) => setGraceMinutes(Number(e.target.value))}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
            </div>
            <button
              type="submit"
              disabled={saving}
              className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 disabled:opacity-60"
            >
              {saving ? "Saving..." : "Save Check-In"}
            </button>
          </form>
        </Card>

        <div className="lg:col-span-7 space-y-3">
          <h2 className="font-title text-title-lg">Your Check-Ins ({items.length})</h2>
          {items.length === 0 ? (
            <EmptyState
              icon="timer"
              title="No check-ins scheduled"
              description="Schedule a safety check-in so trusted contacts can be notified if you miss your arrival window."
            />
          ) : (
            items.map((c) => (
              <Card key={c.id} className="space-y-3">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div>
                    <h3 className="font-title text-title-md">{c.title}</h3>
                    <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                      Destination: {c.destination}
                    </p>
                    <p className="text-[12px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant mt-0.5">
                      Reminder: {new Date(c.reminder_at).toLocaleString()} · Escalation:{" "}
                      {new Date(c.escalation_at).toLocaleString()} (+{c.grace_minutes}m)
                    </p>
                  </div>
                  <StatusPill
                    label={c.status === "escalated" ? "MISSED / ESCALATED" : c.is_overdue ? "OVERDUE" : c.status.toUpperCase()}
                    tone={c.status === "confirmed" ? "safe" : c.status === "escalated" || c.is_overdue ? "emergency" : "caution"}
                  />
                </div>
                <div className="flex flex-wrap gap-2">
                  {c.status !== "confirmed" ? (
                    <>
                      <button
                        type="button"
                        onClick={() => handleConfirm(c.id)}
                        className="px-3.5 py-1.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm inline-flex items-center gap-1"
                      >
                        <Icon name="check_circle" className="text-[16px]" />
                        Confirm Safe
                      </button>
                      <button
                        type="button"
                        onClick={() => handleExtend(c.id)}
                        className="px-3.5 py-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm"
                      >
                        +10m Grace
                      </button>
                    </>
                  ) : null}
                  <button
                    type="button"
                    onClick={() => handleDelete(c.id)}
                    className="px-3 py-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-emergency hover:text-emergency"
                  >
                    Delete
                  </button>
                </div>
              </Card>
            ))
          )}
        </div>
      </div>
    </div>
  );
}

export default function SmartCheckInPage() {
  return (
    <AuthGate title="Sign in to manage Safety Check-Ins" description="Scheduled check-ins and missed-arrival escalations are linked to your account and emergency contacts.">
      <CheckInContent />
    </AuthGate>
  );
}
