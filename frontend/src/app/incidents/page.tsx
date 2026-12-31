"use client";

import React, { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { incidentsApi, type BackendIncident } from "@/services/phase2-api";
import { ApiClientError } from "@/lib/api-client";

export default function CommunityIncidentsPage() {
  const { isAuthenticated, user, showToast } = useGuardX();
  const [incidents, setIncidents] = useState<BackendIncident[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("All");
  const [statusFilter, setStatusFilter] = useState("All");

  // Create form
  const [title, setTitle] = useState("");
  const [location, setLocation] = useState("");
  const [category, setCategory] = useState("Lighting");
  const [severity, setSeverity] = useState<"Low" | "Moderate" | "High">("Moderate");
  const [description, setDescription] = useState("");
  const [submitting, setSubmitting] = useState(false);

  const loadIncidents = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const list = await incidentsApi.list({
        category: categoryFilter,
        status: statusFilter,
        q: search,
      });
      setIncidents(list);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load community safety reports.");
    } finally {
      setLoading(false);
    }
  }, [categoryFilter, statusFilter, search]);

  useEffect(() => {
    loadIncidents();
  }, [loadIncidents]);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!isAuthenticated) {
      showToast("Please sign in to submit a safety report.");
      return;
    }
    if (title.trim().length < 3 || location.trim().length < 2 || description.trim().length < 5) {
      showToast("Complete title, location, and description before submitting.");
      return;
    }
    setSubmitting(true);
    try {
      let coords: { latitude?: number; longitude?: number } = {};
      if (typeof navigator !== "undefined" && "geolocation" in navigator) {
        coords = await new Promise((resolve) => {
          navigator.geolocation.getCurrentPosition(
            (pos) => resolve({ latitude: pos.coords.latitude, longitude: pos.coords.longitude }),
            () => resolve({}),
            { timeout: 3000 }
          );
        });
      }
      const created = await incidentsApi.create({
        title: title.trim(),
        location_label: location.trim(),
        category,
        severity,
        description: description.trim(),
        ...coords,
      });
      setIncidents((prev) => [created, ...prev]);
      setTitle("");
      setLocation("");
      setDescription("");
      showToast("Safety report saved permanently to the database.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to submit report.");
    } finally {
      setSubmitting(false);
    }
  };

  const handleVerify = async (id: string) => {
    if (!isAuthenticated) {
      showToast("Sign in to confirm community reports.");
      return;
    }
    try {
      const updated = await incidentsApi.verify(id);
      setIncidents((prev) => prev.map((inc) => (inc.id === updated.id ? updated : inc)));
      showToast("Confirmation recorded.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to confirm report.");
    }
  };

  const handleDelete = async (id: string) => {
    try {
      await incidentsApi.remove(id);
      setIncidents((prev) => prev.filter((i) => i.id !== id));
      showToast("Report deleted.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to delete report.");
    }
  };

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Community Incident Reporting"
        subtitle="Persistent community safety reports with categories, location, verification, and status"
      />

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        {/* Report Form */}
        <Card className="xl:col-span-5 space-y-4 h-fit">
          <h2 className="font-title text-title-lg">Report a Safety Hazard</h2>
          {!isAuthenticated ? (
            <div className="rounded-md border border-electric-cyan/30 bg-electric-cyan/5 p-3 text-body-sm space-y-2">
              <p>Sign in to submit persistent safety reports and confirm incidents.</p>
              <Link href="/auth?next=/incidents" className="inline-block font-label text-electric-cyan hover:underline">
                Sign In / Create Account →
              </Link>
            </div>
          ) : null}
          <form onSubmit={handleSubmit} className="space-y-3">
            <div>
              <label className="block text-label-sm font-label mb-1">Hazard Title</label>
              <input
                type="text"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="e.g., Broken streetlight on corner"
                className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
              />
            </div>
            <div>
              <label className="block text-label-sm font-label mb-1">Location</label>
              <input
                type="text"
                value={location}
                onChange={(e) => setLocation(e.target.value)}
                placeholder="e.g., 5th & Howard St"
                className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
              />
            </div>
            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-label-sm font-label mb-1">Category</label>
                <select
                  value={category}
                  onChange={(e) => setCategory(e.target.value)}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                >
                  <option value="Lighting">Lighting</option>
                  <option value="Transit">Transit</option>
                  <option value="Hazard">Hazard</option>
                  <option value="Suspicious Activity">Suspicious Activity</option>
                  <option value="Weather">Weather</option>
                  <option value="Medical">Medical</option>
                </select>
              </div>
              <div>
                <label className="block text-label-sm font-label mb-1">Severity</label>
                <select
                  value={severity}
                  onChange={(e) => setSeverity(e.target.value as "Low" | "Moderate" | "High")}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                >
                  <option value="Low">Low</option>
                  <option value="Moderate">Moderate</option>
                  <option value="High">High</option>
                </select>
              </div>
            </div>
            <div>
              <label className="block text-label-sm font-label mb-1">Description</label>
              <textarea
                rows={3}
                value={description}
                onChange={(e) => setDescription(e.target.value)}
                placeholder="Share objective details to help others stay aware..."
                className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
              />
            </div>
            <button
              type="submit"
              disabled={submitting || !isAuthenticated}
              className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 disabled:opacity-50"
            >
              {submitting ? "Saving..." : "Submit Incident Report"}
            </button>
          </form>
        </Card>

        {/* Community Feed */}
        <div className="xl:col-span-7 space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-2">
            <input
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search incidents..."
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <select
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            >
              <option value="All">All Categories</option>
              <option value="Lighting">Lighting</option>
              <option value="Transit">Transit</option>
              <option value="Hazard">Hazard</option>
              <option value="Suspicious Activity">Suspicious Activity</option>
              <option value="Weather">Weather</option>
              <option value="Medical">Medical</option>
            </select>
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            >
              <option value="All">All Statuses</option>
              <option value="under_review">Under Review</option>
              <option value="verified">Verified</option>
              <option value="resolved">Resolved</option>
            </select>
          </div>

          <h2 className="font-title text-title-lg">Community Safety Feed ({incidents.length})</h2>

          {loading ? (
            <LoadingState label="Loading community reports..." />
          ) : error ? (
            <ErrorState description={error} onRetry={loadIncidents} />
          ) : incidents.length === 0 ? (
            <EmptyState
              icon="campaign"
              title="No safety reports yet"
              description="Submit the first community hazard report using the form, or adjust your filters."
            />
          ) : (
            <div className="space-y-3">
              {incidents.map((inc) => (
                <Card key={inc.id} className="space-y-2.5">
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div>
                      <div className="flex flex-wrap items-center gap-2 mb-1">
                        <span className="font-mono text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant">
                          {inc.id.slice(0, 8)}
                        </span>
                        <StatusPill
                          label={inc.moderation_status.replace("_", " ")}
                          tone={inc.moderation_status === "verified" || inc.moderation_status === "resolved" ? "safe" : "caution"}
                        />
                        <StatusPill label={inc.severity} tone={inc.severity === "High" ? "emergency" : "neutral"} />
                      </div>
                      <h3 className="font-title text-title-md">{inc.title}</h3>
                      <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                        {inc.location_label} · {inc.category} · by {inc.reporter_label} ·{" "}
                        {new Date(inc.created_at).toLocaleString()}
                      </p>
                    </div>
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        onClick={() => handleVerify(inc.id)}
                        className={`inline-flex items-center gap-1 rounded-md border px-3 py-1.5 font-label text-label-sm transition-colors ${
                          inc.user_has_verified
                            ? "border-safe bg-safe-container/40 text-on-safe-container"
                            : "border-light-outline-variant dark:border-dark-outline-variant hover:border-electric-cyan"
                        }`}
                      >
                        <Icon name="thumb_up" className="text-[15px]" />
                        {inc.user_has_verified ? "Confirmed" : "Confirm"} ({inc.verified_count})
                      </button>
                      {user && inc.reporter_id === user.id ? (
                        <button
                          type="button"
                          onClick={() => handleDelete(inc.id)}
                          className="p-1.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant hover:border-emergency hover:text-emergency"
                          aria-label="Delete report"
                        >
                          <Icon name="delete" className="text-[16px]" />
                        </button>
                      ) : null}
                    </div>
                  </div>
                  <p className="text-body-sm">{inc.description}</p>
                </Card>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
