"use client";

import React, { useCallback, useEffect, useState } from "react";
import Link from "next/link";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { contactsApi, locationsApi, type BackendContact, type BackendLocationShare } from "@/services/phase2-api";
import { ApiClientError } from "@/lib/api-client";
import { validatePhone } from "@/lib/utils";

function SafetyCircleContent() {
  const { showToast } = useGuardX();
  const [contacts, setContacts] = useState<BackendContact[]>([]);
  const [shares, setShares] = useState<BackendLocationShare[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Add / Edit Contact form
  const [showForm, setShowForm] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [name, setName] = useState("");
  const [relationship, setRelationship] = useState("Trusted Contact");
  const [phone, setPhone] = useState("");
  const [email, setEmail] = useState("");
  const [priority, setPriority] = useState(1);
  const [smsEnabled, setSmsEnabled] = useState(true);
  const [pushEnabled, setPushEnabled] = useState(true);
  const [saving, setSaving] = useState(false);

  // Live Location Sharing form
  const [shareRecipient, setShareRecipient] = useState("");
  const [shareMinutes, setShareMinutes] = useState(60);
  const [shareConsent, setShareConsent] = useState(false);
  const [lastCreatedToken, setLastCreatedToken] = useState<string | null>(null);
  const [sharingBusy, setSharingBusy] = useState(false);

  const loadAll = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [cList, sList] = await Promise.all([contactsApi.list(), locationsApi.listShares()]);
      setContacts(cList);
      setShares(sList);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load Safety Circle data.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const resetForm = () => {
    setEditingId(null);
    setName("");
    setRelationship("Trusted Contact");
    setPhone("");
    setEmail("");
    setPriority(contacts.length + 1);
    setSmsEnabled(true);
    setPushEnabled(true);
    setShowForm(false);
  };

  const handleEdit = (c: BackendContact) => {
    setEditingId(c.id);
    setName(c.name);
    setRelationship(c.relationship_label);
    setPhone(c.phone);
    setEmail(c.email || "");
    setPriority(c.priority);
    setSmsEnabled(c.sms_enabled);
    setPushEnabled(c.push_enabled);
    setShowForm(true);
  };

  const handleSaveContact = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !validatePhone(phone)) {
      showToast("Provide a valid name and phone number.");
      return;
    }
    setSaving(true);
    try {
      if (editingId) {
        const updated = await contactsApi.update(editingId, {
          name: name.trim(),
          relationship_label: relationship.trim() || "Trusted Contact",
          phone: phone.trim(),
          email: email.trim() || null,
          priority,
          sms_enabled: smsEnabled,
          push_enabled: pushEnabled,
        });
        setContacts((prev) =>
          prev.map((c) => (c.id === updated.id ? updated : c)).sort((a, b) => a.priority - b.priority)
        );
        showToast(`${updated.name} updated.`);
      } else {
        const created = await contactsApi.create({
          name: name.trim(),
          relationship_label: relationship.trim() || "Trusted Contact",
          phone: phone.trim(),
          email: email.trim() || null,
          priority,
          sms_enabled: smsEnabled,
          push_enabled: pushEnabled,
        });
        setContacts((prev) => [...prev, created].sort((a, b) => a.priority - b.priority));
        showToast(`${created.name} saved to your Safety Circle.`);
      }
      resetForm();
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to save contact.");
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (c: BackendContact) => {
    try {
      await contactsApi.remove(c.id);
      setContacts((prev) => prev.filter((item) => item.id !== c.id));
      showToast(`${c.name} removed.`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to delete contact.");
    }
  };

  const handleCreateShare = async () => {
    if (!shareConsent) {
      showToast("Check the consent box before sharing your live location.");
      return;
    }
    if (!shareRecipient.trim()) {
      showToast("Enter who will receive this live location link.");
      return;
    }
    setSharingBusy(true);
    try {
      let coords: { latitude?: number; longitude?: number; accuracy_meters?: number } = {};
      if (typeof navigator !== "undefined" && "geolocation" in navigator) {
        coords = await new Promise((resolve) => {
          navigator.geolocation.getCurrentPosition(
            (pos) =>
              resolve({
                latitude: pos.coords.latitude,
                longitude: pos.coords.longitude,
                accuracy_meters: pos.coords.accuracy,
              }),
            () => resolve({}),
            { timeout: 4500 }
          );
        });
      }
      const created = await locationsApi.createShare({
        recipient_label: shareRecipient.trim(),
        duration_minutes: shareMinutes,
        permission_granted: true,
        ...coords,
      });
      setShares((prev) => [created, ...prev]);
      setLastCreatedToken(created.share_token);
      setShareRecipient("");
      setShareConsent(false);
      showToast(`Live location share created (expires in ${shareMinutes} min).`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Unable to create location share.");
    } finally {
      setSharingBusy(false);
    }
  };

  const handleRevokeShare = async (shareId: string) => {
    try {
      await locationsApi.revokeShare(shareId);
      setShares((prev) => prev.map((s) => (s.id === shareId ? { ...s, revoked: true, is_active: false } : s)));
      showToast("Location sharing stopped immediately.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to stop sharing.");
    }
  };

  if (loading) return <LoadingState label="Loading your saved Safety Circle..." />;
  if (error) return <ErrorState description={error} onRetry={loadAll} />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Safety Circle"
        subtitle="Persistent trusted contacts CRUD and permission-based expiring location sharing"
        right={
          <button
            type="button"
            onClick={() => {
              if (showForm) {
                resetForm();
              } else {
                setPriority(contacts.length + 1);
                setShowForm(true);
              }
            }}
            className="inline-flex items-center gap-1.5 rounded-md bg-electric-cyan text-midnight-navy px-4 py-2 font-label text-label-sm hover:opacity-90"
          >
            <Icon name={showForm ? "close" : "person_add"} className="text-[18px]" />
            {showForm ? "Cancel" : "Add Contact"}
          </button>
        }
      />

      {showForm ? (
        <Card className="space-y-3 border-electric-cyan/50">
          <h2 className="font-title text-title-md">{editingId ? "Edit Trusted Contact" : "Add Trusted Contact"}</h2>
          <form onSubmit={handleSaveContact} className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-3">
            <input
              type="text"
              value={name}
              onChange={(e) => setName(e.target.value)}
              placeholder="Full name *"
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <input
              type="text"
              value={relationship}
              onChange={(e) => setRelationship(e.target.value)}
              placeholder="Relationship"
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <input
              type="tel"
              value={phone}
              onChange={(e) => setPhone(e.target.value)}
              placeholder="Phone (+1 415 555 0100) *"
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="Email (optional, for SMTP alerts)"
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <input
              type="number"
              min={1}
              max={20}
              value={priority}
              onChange={(e) => setPriority(Number(e.target.value))}
              placeholder="Priority (1 = highest)"
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
            <div className="flex items-center gap-4 px-2 text-body-sm">
              <label className="inline-flex items-center gap-1.5 cursor-pointer">
                <input
                  type="checkbox"
                  checked={smsEnabled}
                  onChange={(e) => setSmsEnabled(e.target.checked)}
                  className="accent-[#00E5FF]"
                />
                SMS
              </label>
              <label className="inline-flex items-center gap-1.5 cursor-pointer">
                <input
                  type="checkbox"
                  checked={pushEnabled}
                  onChange={(e) => setPushEnabled(e.target.checked)}
                  className="accent-[#00E5FF]"
                />
                Push
              </label>
            </div>
            <button
              type="submit"
              disabled={saving}
              className="md:col-span-2 lg:col-span-3 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md py-2.5 hover:opacity-90 disabled:opacity-60"
            >
              {saving ? "Saving..." : editingId ? "Save Changes" : "Save Trusted Contact"}
            </button>
          </form>
        </Card>
      ) : null}

      {/* Priority Contacts */}
      <div className="space-y-3">
        <h2 className="font-title text-title-lg">Priority Contacts ({contacts.length})</h2>
        {contacts.length === 0 ? (
          <EmptyState
            icon="group_add"
            title="No trusted contacts yet"
            description="Add at least one emergency contact so SOS alerts know who to notify."
            action={
              <button
                type="button"
                onClick={() => setShowForm(true)}
                className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm"
              >
                Add First Contact
              </button>
            }
          />
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-gutter-lg">
            {contacts.map((c) => {
              const initials = c.name
                .split(/\s+/)
                .map((p) => p[0]?.toUpperCase())
                .slice(0, 2)
                .join("");
              return (
                <Card key={c.id} className="space-y-4">
                  <div className="flex items-start justify-between gap-2">
                    <div className="flex items-center gap-3 min-w-0">
                      <div className="w-11 h-11 rounded-full bg-midnight-navy border border-electric-cyan/40 text-electric-cyan flex items-center justify-center font-label text-label-md shrink-0">
                        {initials || "TC"}
                      </div>
                      <div className="min-w-0">
                        <p className="font-title text-title-md truncate">{c.name}</p>
                        <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant truncate">
                          {c.relationship_label}
                        </p>
                      </div>
                    </div>
                    <StatusPill label={`P${c.priority}`} tone="cyan" />
                  </div>

                  <div className="space-y-1 text-body-sm font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                    <p>{c.phone}</p>
                    {c.email ? <p className="truncate">{c.email}</p> : null}
                    <p className="text-[11px]">
                      Channels: {[c.sms_enabled ? "SMS" : null, c.push_enabled ? "Push" : null, c.email ? "Email" : null].filter(Boolean).join(" · ") || "None"}
                    </p>
                  </div>

                  <div className="grid grid-cols-2 gap-2">
                    <button
                      type="button"
                      onClick={() => handleEdit(c)}
                      className="py-2 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-electric-cyan inline-flex items-center justify-center gap-1.5"
                    >
                      <Icon name="edit" className="text-[16px]" />
                      Edit
                    </button>
                    <button
                      type="button"
                      onClick={() => handleDelete(c)}
                      className="py-2 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-emergency hover:text-emergency inline-flex items-center justify-center gap-1.5"
                    >
                      <Icon name="delete" className="text-[16px]" />
                      Delete
                    </button>
                  </div>
                </Card>
              );
            })}
          </div>
        )}
      </div>

      {/* Permission-Based Live Location Sharing */}
      <Card className="space-y-4">
        <div>
          <h2 className="font-title text-title-lg">Permission-Based Live Location Sharing</h2>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            Share links automatically expire and can be stopped anytime with one click.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-12 gap-3 items-end">
          <div className="md:col-span-5">
            <label className="block text-label-sm font-label mb-1">Recipient Label</label>
            <input
              type="text"
              value={shareRecipient}
              onChange={(e) => setShareRecipient(e.target.value)}
              placeholder="e.g., Family Group / Walk Home"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm focus:outline-none focus:border-electric-cyan"
            />
          </div>
          <div className="md:col-span-3">
            <label className="block text-label-sm font-label mb-1">Auto-Expiry</label>
            <select
              value={shareMinutes}
              onChange={(e) => setShareMinutes(Number(e.target.value))}
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            >
              <option value={15}>15 minutes</option>
              <option value={60}>1 hour</option>
              <option value={180}>3 hours</option>
              <option value={720}>12 hours</option>
            </select>
          </div>
          <div className="md:col-span-4">
            <button
              type="button"
              disabled={sharingBusy}
              onClick={handleCreateShare}
              className="w-full py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm hover:opacity-90 disabled:opacity-60"
            >
              {sharingBusy ? "Requesting GPS..." : "Create Expiring Share Link"}
            </button>
          </div>
        </div>

        <label className="flex items-start gap-2 text-body-sm cursor-pointer">
          <input
            type="checkbox"
            checked={shareConsent}
            onChange={(e) => setShareConsent(e.target.checked)}
            className="mt-0.5 accent-[#00E5FF]"
          />
          <span>
            I explicitly grant permission to share my current GPS location until expiry or until I click Stop Sharing.
          </span>
        </label>

        {lastCreatedToken ? (
          <div className="rounded-md border border-electric-cyan/40 bg-electric-cyan/10 p-3 flex flex-wrap items-center justify-between gap-2">
            <span className="font-mono text-[12px] break-all">Share Link: /share/{lastCreatedToken}</span>
            <Link
              href={`/share/${lastCreatedToken}`}
              className="px-3 py-1 rounded bg-electric-cyan text-midnight-navy font-label text-label-sm"
            >
              Open Live View
            </Link>
          </div>
        ) : null}

        {shares.length > 0 ? (
          <div className="divide-y divide-light-outline-variant/60 dark:divide-dark-outline-variant/60 pt-2">
            {shares.map((sh) => (
              <div key={sh.id} className="py-3 flex flex-wrap items-center justify-between gap-3">
                <div>
                  <p className="font-label text-label-md">{sh.recipient_label}</p>
                  <p className="text-[12px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                    Expires: {new Date(sh.expires_at).toLocaleString()}
                    {sh.last_latitude !== null && sh.last_longitude !== null
                      ? ` · ${sh.last_latitude.toFixed(4)}, ${sh.last_longitude.toFixed(4)}`
                      : " · No GPS fix yet"}
                  </p>
                </div>
                <div className="flex items-center gap-2">
                  <StatusPill label={sh.is_active ? "Active" : sh.revoked ? "Stopped" : "Expired"} tone={sh.is_active ? "safe" : "neutral"} />
                  {sh.is_active ? (
                    <button
                      type="button"
                      onClick={() => handleRevokeShare(sh.id)}
                      className="px-3 py-1.5 rounded-md border border-emergency/50 text-emergency font-label text-label-sm hover:bg-emergency/10"
                    >
                      Stop Sharing
                    </button>
                  ) : null}
                </div>
              </div>
            ))}
          </div>
        ) : null}
      </Card>
    </div>
  );
}

export default function SafetyCirclePage() {
  return (
    <AuthGate title="Sign in to manage your Safety Circle" description="Your trusted contacts and live location share links are stored securely under your account.">
      <SafetyCircleContent />
    </AuthGate>
  );
}
