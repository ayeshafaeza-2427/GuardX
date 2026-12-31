"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { useGuardX } from "@/hooks/use-guardx-context";
import { guardiansApi, type GuardianProfile, type GuardianReqRecord } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";

function GuardiansContent() {
  const { showToast } = useGuardX();
  const [profile, setProfile] = useState<GuardianProfile | null>(null);
  const [requests, setRequests] = useState<GuardianReqRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [corridor, setCorridor] = useState("");
  const [urgency, setUrgency] = useState<"LOW" | "MEDIUM" | "HIGH">("MEDIUM");
  const [summary, setSummary] = useState("");

  const loadAll = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [me, list] = await Promise.all([guardiansApi.me(), guardiansApi.listRequests()]);
      setProfile(me);
      setRequests(list);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load Community Guardian Hub.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const handleRegister = async () => {
    try {
      const g = await guardiansApi.register(1000);
      setProfile(g);
      showToast(`Registered as Guardian (${g.badge_code}). Pending admin KYC approval.`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Registration failed.");
    }
  };

  const handleDutyToggle = async () => {
    if (!profile) return;
    try {
      const upd = await guardiansApi.setDuty(!profile.on_duty);
      setProfile(upd);
      showToast(`Guardian duty set to ${upd.on_duty ? "On Duty" : "Off Duty"}.`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Unable to change duty status.");
    }
  };

  const handleCreateRequest = async (e: React.FormEvent) => {
    e.preventDefault();
    if (corridor.trim().length < 3 || summary.trim().length < 5) {
      showToast("Provide a corridor and brief summary.");
      return;
    }
    try {
      const req = await guardiansApi.createRequest({
        corridor: corridor.trim(),
        request_type: "Escort Request",
        urgency,
        summary: summary.trim(),
      });
      setRequests((prev) => [req, ...prev]);
      setCorridor("");
      setSummary("");
      showToast("Peer assistance request posted (volunteer network, not EMS dispatch).");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to post request.");
    }
  };

  const handleAccept = async (id: string) => {
    try {
      const upd = await guardiansApi.acceptRequest(id);
      setRequests((prev) => prev.map((r) => (r.id === id ? upd : r)));
      showToast("Request accepted for peer coordination.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Only approved guardians may accept requests.");
    }
  };

  const handleStatus = async (id: string, st: "completed" | "cancelled" | "reported") => {
    try {
      const upd = await guardiansApi.updateStatus(id, st);
      setRequests((prev) => prev.map((r) => (r.id === id ? upd : r)));
      showToast(`Request marked ${st}.`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to update request.");
    }
  };

  if (loading) return <LoadingState label="Loading Community Guardian Hub..." />;
  if (error) return <ErrorState description={error} onRetry={loadAll} />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Community Guardian Hub"
        subtitle="Volunteer registration, admin KYC verification, and peer assistance requests (not emergency services dispatch)"
        right={
          profile ? (
            <button
              type="button"
              onClick={handleDutyToggle}
              className="px-4 py-2 rounded-full border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm"
            >
              {profile.badge_code} · KYC: {profile.kyc_status.toUpperCase()} · {profile.on_duty ? "ON DUTY" : "OFF DUTY"}
            </button>
          ) : (
            <button
              type="button"
              onClick={handleRegister}
              className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm"
            >
              Register as Guardian
            </button>
          )
        }
      />

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        <Card className="xl:col-span-5 space-y-4 h-fit">
          <h2 className="font-title text-title-lg">Request Peer Assistance</h2>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            Community Guardians are verified volunteers for accompaniment and safety presence. For life-safety danger,
            call local emergency services directly.
          </p>
          <form onSubmit={handleCreateRequest} className="space-y-3">
            <input
              type="text"
              value={corridor}
              onChange={(e) => setCorridor(e.target.value)}
              placeholder="Location / Corridor *"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <select
              value={urgency}
              onChange={(e) => setUrgency(e.target.value as "LOW" | "MEDIUM" | "HIGH")}
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            >
              <option value="LOW">LOW</option>
              <option value="MEDIUM">MEDIUM</option>
              <option value="HIGH">HIGH</option>
            </select>
            <textarea
              rows={3}
              value={summary}
              onChange={(e) => setSummary(e.target.value)}
              placeholder="Describe the assistance requested..."
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <button type="submit" className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md">
              Submit Assistance Request
            </button>
          </form>
        </Card>

        <div className="xl:col-span-7 space-y-3">
          <h2 className="font-title text-title-lg">Assistance Requests ({requests.length})</h2>
          {requests.length === 0 ? (
            <EmptyState
              icon="verified_user"
              title="No assistance requests visible"
              description="Submit a request on the left. Only admin-approved guardians can view and accept all open community requests."
            />
          ) : (
            requests.map((r) => (
              <Card key={r.id} className="space-y-3">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div>
                    <div className="flex items-center gap-2 mb-1">
                      <StatusPill
                        label={r.urgency}
                        tone={r.urgency === "HIGH" ? "emergency" : r.urgency === "MEDIUM" ? "caution" : "cyan"}
                      />
                      <StatusPill label={r.status.toUpperCase()} tone={r.status === "accepted" || r.status === "completed" ? "safe" : "neutral"} />
                    </div>
                    <h3 className="font-title text-title-md">{r.corridor}</h3>
                    <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                      {r.summary}
                    </p>
                  </div>
                </div>
                <div className="flex flex-wrap gap-2">
                  {r.status === "open" && profile?.kyc_status === "approved" ? (
                    <button
                      type="button"
                      onClick={() => handleAccept(r.id)}
                      className="px-3.5 py-1.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm"
                    >
                      Accept Request
                    </button>
                  ) : null}
                  {r.status !== "completed" && r.status !== "cancelled" ? (
                    <button
                      type="button"
                      onClick={() => handleStatus(r.id, "completed")}
                      className="px-3.5 py-1.5 rounded-md border border-safe/50 text-safe font-label text-label-sm"
                    >
                      Mark Completed
                    </button>
                  ) : null}
                  <button
                    type="button"
                    onClick={() => handleStatus(r.id, "reported")}
                    className="px-3.5 py-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-emergency hover:text-emergency"
                  >
                    Report Abuse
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

export default function CommunityGuardianHubPage() {
  return (
    <AuthGate title="Sign in to access Community Guardian Hub" description="Guardian registration, KYC verification, and peer assistance requests require authentication.">
      <GuardiansContent />
    </AuthGate>
  );
}
