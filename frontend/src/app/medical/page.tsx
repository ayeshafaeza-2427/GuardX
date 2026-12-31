"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { Card, DemoDisclaimerBanner, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { profileApi, type BackendMedicalProfile } from "@/services/phase2-api";
import { guardxService } from "@/services/guardx-service";
import { ApiClientError } from "@/lib/api-client";

export default function MedicalProfileOfflinePage() {
  const { isAuthenticated, showToast } = useGuardX();
  const [tab, setTab] = useState<"offline" | "medical">("medical");
  const [profile, setProfile] = useState<BackendMedicalProfile | null>(null);
  const [allergiesText, setAllergiesText] = useState("");
  const [conditionsText, setConditionsText] = useState("");
  const [medicationsText, setMedicationsText] = useState("");
  const [saving, setSaving] = useState(false);
  const [smsSimulated, setSmsSimulated] = useState<string | null>(null);

  useEffect(() => {
    if (isAuthenticated) {
      profileApi
        .getMedical()
        .then((med) => {
          setProfile(med);
          setAllergiesText(med.allergies.join(", "));
          setConditionsText(med.conditions.join(", "));
          setMedicationsText(med.medications.join(", "));
        })
        .catch(() => {
          setProfile(null);
        });
    } else {
      guardxService.getMedicalProfile().then((res) => {
        const d = res.data;
        setProfile({
          full_name: d.fullName,
          blood_type: d.bloodType,
          allergies: d.allergies,
          conditions: d.conditions,
          medications: d.medications,
          organ_donor: d.organDonor,
          emergency_notes: d.emergencyNotes,
          primary_physician: d.primaryPhysician,
          share_on_sos_consent: d.shareOnSosConsent,
          qr_visible_consent: d.qrVisibleConsent,
        });
        setAllergiesText(d.allergies.join(", "));
        setConditionsText(d.conditions.join(", "));
        setMedicationsText(d.medications.join(", "));
      });
    }
  }, [isAuthenticated]);

  if (!profile) return <LoadingState label="Loading Medical Profile & Offline Mode..." />;

  const parseList = (raw: string) =>
    raw
      .split(",")
      .map((s) => s.trim())
      .filter(Boolean);

  const handleSaveMedical = async () => {
    if (!isAuthenticated) {
      showToast("Sign in to persist your medical profile on the backend.");
      return;
    }
    setSaving(true);
    try {
      const updated = await profileApi.saveMedical({
        blood_type: profile.blood_type,
        allergies: parseList(allergiesText),
        conditions: parseList(conditionsText),
        medications: parseList(medicationsText),
        organ_donor: profile.organ_donor,
        emergency_notes: profile.emergency_notes,
        primary_physician: profile.primary_physician,
        share_on_sos_consent: profile.share_on_sos_consent,
        qr_visible_consent: profile.qr_visible_consent,
      });
      setProfile(updated);
      showToast("Medical profile & consent saved to database.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to save medical profile.");
    } finally {
      setSaving(false);
    }
  };

  const simulateOfflineSms = () => {
    const payload = `GUARDX-TEST-SMS | ${profile.full_name} | Blood:${profile.blood_type || "Unknown"} | Allergy:${parseList(allergiesText).join(",") || "None"} | TEST ONLY`;
    setSmsSimulated(payload);
    showToast("Offline SMS SOS payload generated (TEST ONLY — nothing sent).");
  };

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Medical & Offline Mode"
        subtitle="Consent-gated emergency medical profile, Emergency QR Card, and offline SMS formatter"
        right={
          <StatusPill
            label={isAuthenticated ? "Synced to Backend" : "Preview Only (Sign in to save)"}
            tone={isAuthenticated ? "safe" : "caution"}
            icon={isAuthenticated ? "verified_user" : "info"}
          />
        }
      />

      {!isAuthenticated ? (
        <DemoDisclaimerBanner text="Viewing demonstration placeholder fields. Sign in to save your real consent-gated medical profile." />
      ) : null}

      {/* Tabs */}
      <div className="inline-flex p-1 rounded-lg bg-light-surface-container dark:bg-dark-surface-container border border-light-outline-variant dark:border-dark-outline-variant">
        <button
          type="button"
          onClick={() => setTab("medical")}
          className={`px-4 py-2 rounded-md font-label text-label-sm transition-colors ${
            tab === "medical"
              ? "bg-electric-cyan text-midnight-navy"
              : "text-light-on-surface-variant dark:text-dark-on-surface-variant"
          }`}
        >
          Medical Profile &amp; QR Card
        </button>
        <button
          type="button"
          onClick={() => setTab("offline")}
          className={`px-4 py-2 rounded-md font-label text-label-sm transition-colors ${
            tab === "offline"
              ? "bg-electric-cyan text-midnight-navy"
              : "text-light-on-surface-variant dark:text-dark-on-surface-variant"
          }`}
        >
          Offline Emergency
        </button>
      </div>

      {tab === "offline" ? (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-gutter-lg">
          <Card className="lg:col-span-7 space-y-4">
            <h2 className="font-title text-title-lg">Offline SMS SOS Formatter</h2>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              Generates a compact emergency SMS packet you can review without sending any external messages.
            </p>
            <button
              type="button"
              onClick={simulateOfflineSms}
              className="w-full py-3 rounded-md bg-emergency text-white font-label text-label-md hover:opacity-90"
            >
              Simulate Offline SMS SOS (Test Only)
            </button>

            {smsSimulated ? (
              <div className="rounded-md border border-caution/50 bg-caution-container/30 p-3 space-y-1">
                <p className="text-label-sm font-label text-on-caution-container">
                  Generated SMS Payload (NOT TRANSMITTED)
                </p>
                <p className="font-mono text-[12px] break-all">{smsSimulated}</p>
              </div>
            ) : null}
          </Card>

          <Card className="lg:col-span-5 space-y-3">
            <h2 className="font-title text-title-md">Emergency Checklist</h2>
            <ul className="space-y-2 text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              <li>• Configure trusted contacts in <Link href="/circle" className="text-electric-cyan underline">Safety Circle</Link></li>
              <li>• Record blood type &amp; allergies with consent</li>
              <li>• Keep emergency services direct dial ready</li>
            </ul>
          </Card>
        </div>
      ) : (
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-gutter-lg">
          <Card className="lg:col-span-7 space-y-4">
            <div className="flex items-start justify-between">
              <div>
                <h2 className="font-headline text-headline-md">{profile.full_name}</h2>
                <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                  Protected with explicit consent flags
                </p>
              </div>
              <StatusPill label={`Blood ${profile.blood_type || "Unset"}`} tone="emergency" />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <div>
                <label className="block text-label-sm font-label mb-1">Blood Type</label>
                <input
                  type="text"
                  value={profile.blood_type || ""}
                  onChange={(e) => setProfile({ ...profile, blood_type: e.target.value })}
                  placeholder="e.g., O+"
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
              <div>
                <label className="block text-label-sm font-label mb-1">Primary Physician</label>
                <input
                  type="text"
                  value={profile.primary_physician}
                  onChange={(e) => setProfile({ ...profile, primary_physician: e.target.value })}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
              <div>
                <label className="block text-label-sm font-label mb-1">Allergies (comma-separated)</label>
                <input
                  type="text"
                  value={allergiesText}
                  onChange={(e) => setAllergiesText(e.target.value)}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
              <div>
                <label className="block text-label-sm font-label mb-1">Conditions (comma-separated)</label>
                <input
                  type="text"
                  value={conditionsText}
                  onChange={(e) => setConditionsText(e.target.value)}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
              <div className="sm:col-span-2">
                <label className="block text-label-sm font-label mb-1">Medications (comma-separated)</label>
                <input
                  type="text"
                  value={medicationsText}
                  onChange={(e) => setMedicationsText(e.target.value)}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
              <div className="sm:col-span-2">
                <label className="block text-label-sm font-label mb-1">Emergency Notes</label>
                <textarea
                  rows={2}
                  value={profile.emergency_notes}
                  onChange={(e) => setProfile({ ...profile, emergency_notes: e.target.value })}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
                />
              </div>
            </div>

            <div className="space-y-2 pt-2 border-t border-light-outline-variant/60 dark:border-dark-outline-variant/60">
              <label className="flex items-center justify-between text-body-sm cursor-pointer">
                <span>Organ Donor</span>
                <input
                  type="checkbox"
                  checked={profile.organ_donor}
                  onChange={(e) => setProfile({ ...profile, organ_donor: e.target.checked })}
                  className="accent-[#00E5FF]"
                />
              </label>
              <label className="flex items-center justify-between text-body-sm cursor-pointer">
                <span>Share medical card during active SOS (explicit consent)</span>
                <input
                  type="checkbox"
                  checked={profile.share_on_sos_consent}
                  onChange={(e) => setProfile({ ...profile, share_on_sos_consent: e.target.checked })}
                  className="accent-[#00E5FF]"
                />
              </label>
              <label className="flex items-center justify-between text-body-sm cursor-pointer">
                <span>Enable Emergency QR Card visibility</span>
                <input
                  type="checkbox"
                  checked={profile.qr_visible_consent}
                  onChange={(e) => setProfile({ ...profile, qr_visible_consent: e.target.checked })}
                  className="accent-[#00E5FF]"
                />
              </label>
            </div>

            <button
              type="button"
              disabled={saving}
              onClick={handleSaveMedical}
              className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 disabled:opacity-60"
            >
              {saving ? "Saving..." : isAuthenticated ? "Save Medical Profile" : "Sign In Required to Save"}
            </button>
          </Card>

          {/* Emergency QR Information Card */}
          <Card className="lg:col-span-5 flex flex-col items-center text-center gap-4 h-fit">
            <div className="flex items-center gap-2">
              <Icon name="qr_code_2" className="text-[22px] text-electric-cyan" />
              <h2 className="font-title text-title-lg">Emergency QR Card</h2>
            </div>
            <div className="p-4 rounded-xl bg-white border-2 border-electric-cyan/50">
              <svg width="160" height="160" viewBox="0 0 100 100" aria-label="GuardX Emergency QR Preview">
                <rect width="100" height="100" fill="#ffffff" />
                <rect x="6" y="6" width="26" height="26" fill="#0A1128" />
                <rect x="10" y="10" width="18" height="18" fill="#ffffff" />
                <rect x="14" y="14" width="10" height="10" fill="#006875" />
                <rect x="68" y="6" width="26" height="26" fill="#0A1128" />
                <rect x="72" y="10" width="18" height="18" fill="#ffffff" />
                <rect x="76" y="14" width="10" height="10" fill="#006875" />
                <rect x="6" y="68" width="26" height="26" fill="#0A1128" />
                <rect x="10" y="72" width="18" height="18" fill="#ffffff" />
                <rect x="14" y="76" width="10" height="10" fill="#006875" />
                <rect x="42" y="40" width="16" height="16" fill="#006875" />
                <rect x="40" y="10" width="8" height="8" fill="#0A1128" />
                <rect x="52" y="20" width="10" height="6" fill="#0A1128" />
                <rect x="14" y="46" width="12" height="6" fill="#0A1128" />
                <rect x="68" y="44" width="14" height="6" fill="#0A1128" />
                <rect x="46" y="68" width="12" height="12" fill="#0A1128" />
                <rect x="66" y="74" width="20" height="8" fill="#0A1128" />
              </svg>
            </div>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
              QR preview reflects fields you explicitly consent to expose. Scannable dynamic QR hosting arrives in Phase 3.
            </p>
          </Card>
        </div>
      )}
    </div>
  );
}
