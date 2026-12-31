"use client";

import React, { useCallback, useEffect, useRef, useState } from "react";
import Link from "next/link";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { sosApi, type BackendSosEvent } from "@/services/phase2-api";
import { API_CONFIG, ApiClientError, getAccessToken } from "@/lib/api-client";
import { formatDuration } from "@/lib/utils";

function SosContent() {
  const { showToast } = useGuardX();
  const [active, setActive] = useState<BackendSosEvent | null>(null);
  const [history, setHistory] = useState<BackendSosEvent[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [elapsed, setElapsed] = useState(0);

  // Instant one-tap settings
  const [silentMode, setSilentMode] = useState(false);
  const [recordVideo, setRecordVideo] = useState(true);
  const [locationConsent, setLocationConsent] = useState(true);
  const [isSimulated, setIsSimulated] = useState(false);
  const [notes, setNotes] = useState("");
  const [resolutionNotes, setResolutionNotes] = useState("");

  // Real browser camera recording state
  const videoRef = useRef<HTMLVideoElement | null>(null);
  const streamRef = useRef<MediaStream | null>(null);
  const recorderRef = useRef<MediaRecorder | null>(null);
  const chunksRef = useRef<Blob[]>([]);
  const [isRecording, setIsRecording] = useState(false);
  const [recordingStatus, setRecordingStatus] = useState<string | null>(null);

  const stopCameraTracks = useCallback(() => {
    if (streamRef.current) {
      streamRef.current.getTracks().forEach((t) => t.stop());
      streamRef.current = null;
    }
    if (videoRef.current) {
      videoRef.current.srcObject = null;
    }
  }, []);

  const uploadRecordingBlob = useCallback(
    async (blob: Blob, eventId?: string) => {
      const accessToken = getAccessToken();
      if (!accessToken) {
        setRecordingStatus("Recording captured locally (sign in to upload encrypted copy to Vault).");
        return;
      }
      try {
        const fd = new FormData();
        fd.append("title", "Web SOS Video Evidence");
        fd.append("media_type", "video");
        if (eventId) fd.append("event_id", eventId);
        fd.append("notes", "Captured via browser MediaRecorder during GuardX SOS.");
        fd.append("file", blob, `guardx_sos_${Date.now()}.webm`);
        const res = await fetch(`${API_CONFIG.baseUrl}/evidence/upload`, {
          method: "POST",
          headers: { Authorization: `Bearer ${accessToken}` },
          body: fd,
        });
        if (res.ok) {
          setRecordingStatus("Emergency video encrypted & uploaded to your Evidence Vault.");
          showToast("Emergency video uploaded to Evidence Vault.");
        } else {
          setRecordingStatus("Video recorded locally, but Vault upload failed. Check size or connection.");
        }
      } catch {
        setRecordingStatus("Offline: video could not upload to Vault. Download copy below before closing tab.");
      }
    },
    [showToast]
  );

  const startWebRecording = useCallback(
    async (eventId?: string) => {
      if (typeof navigator === "undefined" || !navigator.mediaDevices?.getUserMedia) {
        setRecordingStatus("Browser camera recording is not supported here. SOS alerts continue normally.");
        return;
      }
      try {
        const stream = await navigator.mediaDevices.getUserMedia({ video: true, audio: true });
        streamRef.current = stream;
        if (videoRef.current) {
          videoRef.current.srcObject = stream;
        }
        const mime = MediaRecorder.isTypeSupported("video/webm;codecs=vp8,opus")
          ? "video/webm;codecs=vp8,opus"
          : "video/webm";
        const recorder = new MediaRecorder(stream, { mimeType: mime });
        chunksRef.current = [];
        recorder.ondataavailable = (ev) => {
          if (ev.data.size > 0) chunksRef.current.push(ev.data);
        };
        recorder.onstop = () => {
          const blob = new Blob(chunksRef.current, { type: "video/webm" });
          stopCameraTracks();
          setIsRecording(false);
          if (blob.size > 0) {
            void uploadRecordingBlob(blob, eventId);
          }
        };
        recorderRef.current = recorder;
        recorder.start(1000);
        setIsRecording(true);
        setRecordingStatus("Recording video & audio via browser camera permission.");
      } catch {
        setRecordingStatus("Camera/microphone permission denied or unavailable. SOS alerts continue without video.");
        setIsRecording(false);
      }
    },
    [stopCameraTracks, uploadRecordingBlob]
  );

  const stopWebRecording = useCallback(() => {
    if (recorderRef.current && recorderRef.current.state !== "inactive") {
      recorderRef.current.stop();
    } else {
      stopCameraTracks();
      setIsRecording(false);
    }
  }, [stopCameraTracks]);

  useEffect(() => {
    return () => {
      stopCameraTracks();
    };
  }, [stopCameraTracks]);

  const loadSosState = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [curr, hist] = await Promise.all([sosApi.getActive(), sosApi.getHistory(20)]);
      setActive(curr);
      setHistory(hist);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load SOS incidents.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadSosState();
  }, [loadSosState]);

  useEffect(() => {
    if (!active) {
      setElapsed(0);
      return;
    }
    const updateElapsed = () => {
      const started = new Date(active.created_at).getTime();
      setElapsed(Math.max(0, Math.floor((Date.now() - started) / 1000)));
    };
    updateElapsed();
    const id = window.setInterval(updateElapsed, 1000);
    return () => window.clearInterval(id);
  }, [active]);

  const handleActivate = async () => {
    setBusy(true);
    try {
      let coords: { latitude?: number; longitude?: number; accuracy_meters?: number; location_label?: string } = {};
      let granted = false;
      if (locationConsent && typeof navigator !== "undefined" && "geolocation" in navigator) {
        coords = await new Promise((resolve) => {
          navigator.geolocation.getCurrentPosition(
            (pos) => {
              granted = true;
              resolve({
                latitude: pos.coords.latitude,
                longitude: pos.coords.longitude,
                accuracy_meters: pos.coords.accuracy,
                location_label: `Browser GPS ${pos.coords.latitude.toFixed(5)}, ${pos.coords.longitude.toFixed(5)}`,
              });
            },
            () => resolve({ location_label: "GPS denied or unavailable" }),
            { timeout: 5000 }
          );
        });
      }

      const created = await sosApi.activate({
        mode: silentMode ? "silent" : "standard",
        location_permission_granted: granted,
        latitude: coords.latitude ?? null,
        longitude: coords.longitude ?? null,
        accuracy_meters: coords.accuracy_meters ?? null,
        location_label: coords.location_label ?? (locationConsent ? "GPS unavailable" : "Location declined"),
        trigger_notes: notes.trim() || null,
        is_simulated: isSimulated,
        share_duration_minutes: 120,
      });
      setActive(created);
      setHistory((prev) => [created, ...prev.filter((e) => e.id !== created.id)]);
      setNotes("");
      showToast(
        created.is_simulated
          ? "Test SOS incident created (no real external alerts sent)."
          : "Emergency SOS active. Review individual contact delivery statuses below."
      );
      if (recordVideo) {
        void startWebRecording(created.id);
      }
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to activate SOS.");
    } finally {
      setBusy(false);
    }
  };

  const handleTransition = async (action: "cancel" | "resolve") => {
    if (!active) return;
    if (isRecording) stopWebRecording();
    setBusy(true);
    try {
      const updated =
        action === "cancel"
          ? await sosApi.cancel(active.id, resolutionNotes.trim() || undefined)
          : await sosApi.resolve(active.id, resolutionNotes.trim() || undefined);
      setActive(null);
      setResolutionNotes("");
      setHistory((prev) => prev.map((e) => (e.id === updated.id ? updated : e)));
      showToast(
        action === "cancel"
          ? "Accidental emergency cancelled and live shares revoked."
          : "Marked safe & resolved. Linked live location shares revoked."
      );
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to update incident.");
    } finally {
      setBusy(false);
    }
  };

  const deliveryTone = (status: string): "safe" | "caution" | "emergency" | "cyan" | "neutral" => {
    if (status === "sent" || status === "delivered" || status === "acknowledged") return "safe";
    if (status === "failed") return "emergency";
    if (status === "simulated") return "caution";
    return "neutral";
  };

  if (loading) return <LoadingState label="Loading SOS console..." />;
  if (error) return <ErrorState description={error} onRetry={loadSosState} />;

  return (
    <div className="min-h-screen bg-deep-navy text-soft-mist flex flex-col">
      {/* Top Status Banner */}
      <div className={active ? "bg-coral-red text-white px-4 py-4" : "bg-dark-surface-container-low border-b border-dark-outline-variant px-4 py-4"}>
        <div className="max-w-3xl mx-auto flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-3">
            <Link href="/dashboard" className="p-1.5 rounded-md bg-black/20 hover:bg-black/30" aria-label="Back to dashboard">
              <Icon name="arrow_back" className="text-[20px]" />
            </Link>
            <div>
              <h1 className="font-headline text-[20px] font-bold">
                {active ? "EMERGENCY INCIDENT ACTIVE" : "Instant One-Tap SOS"}
              </h1>
              <p className="text-body-sm opacity-90">
                {active
                  ? `${active.mode.toUpperCase()} · ${active.location_label || "No GPS fix"}`
                  : "Immediate activation with zero countdown delay"}
              </p>
            </div>
          </div>
          {active ? (
            <span className="rounded-md bg-black/25 px-3 py-1.5 font-mono text-title-md font-bold tabular-nums">
              {formatDuration(elapsed)}
            </span>
          ) : (
            <a
              href="tel:112"
              className="inline-flex items-center gap-1.5 rounded-full bg-coral-red text-white px-4 py-2 font-label text-label-sm hover:opacity-90"
            >
              <Icon name="call" className="text-[16px]" />
              Call 112 (India)
            </a>
          )}
        </div>
      </div>

      <div className="flex-1 max-w-3xl w-full mx-auto px-4 py-6 space-y-5">
        {active ? (
          <Card className="bg-dark-surface-container-low border-coral-red/60 space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <div>
                <p className="font-mono text-[12px] text-dark-on-surface-variant">Incident ID: {active.id.slice(0, 8)}</p>
                <p className="text-body-sm mt-0.5">
                  Location:{" "}
                  <strong>
                    {active.latitude !== null && active.longitude !== null
                      ? `${active.latitude.toFixed(5)}, ${active.longitude.toFixed(5)}`
                      : "Unavailable"}
                  </strong>
                </p>
              </div>
              <div className="flex items-center gap-2">
                {isRecording ? <StatusPill label="REC" tone="emergency" icon="fiber_manual_record" /> : null}
                <StatusPill
                  label={active.is_simulated ? "TEST MODE" : "ACTIVE"}
                  tone={active.is_simulated ? "caution" : "emergency"}
                />
              </div>
            </div>

            {isRecording ? (
              <div className="space-y-2">
                <video ref={videoRef} autoPlay muted playsInline className="w-full max-h-60 rounded-lg bg-black object-cover" />
                <button
                  type="button"
                  onClick={stopWebRecording}
                  className="px-4 py-2 rounded-md border border-coral-red text-coral-red text-label-sm hover:bg-coral-red/10"
                >
                  Stop &amp; Upload Video to Evidence Vault
                </button>
              </div>
            ) : null}
            {recordingStatus ? (
              <p className="text-body-sm text-dark-on-surface-variant">{recordingStatus}</p>
            ) : null}

            <div className="space-y-2.5">
              <h2 className="font-title text-title-md text-white">Alert Delivery Status</h2>
              {active.notifications.map((n) => (
                <div
                  key={n.id}
                  className="rounded-md border border-dark-outline-variant bg-dark-surface-container p-3 space-y-1"
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="font-label text-label-md text-white">{n.recipient_label}</span>
                    <StatusPill label={`${n.delivery_status.toUpperCase()} (${n.provider_name})`} tone={deliveryTone(n.delivery_status)} />
                  </div>
                  <p className="text-body-sm text-dark-on-surface-variant">{n.provider_message}</p>
                </div>
              ))}
            </div>

            <div className="space-y-2 pt-2 border-t border-dark-outline-variant">
              <input
                type="text"
                value={resolutionNotes}
                onChange={(e) => setResolutionNotes(e.target.value)}
                placeholder="Optional note when resolving..."
                className="w-full rounded-md border border-dark-outline-variant bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
              />
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                <button
                  type="button"
                  disabled={busy}
                  onClick={() => handleTransition("resolve")}
                  className="py-3 rounded-lg bg-safe text-white font-label text-label-md hover:opacity-90"
                >
                  I&apos;m Safe &amp; Resolve
                </button>
                <button
                  type="button"
                  disabled={busy}
                  onClick={() => handleTransition("cancel")}
                  className="py-3 rounded-lg border border-dark-outline-variant bg-dark-surface-container-high text-white font-label text-label-md hover:border-soft-lavender"
                >
                  Cancel Accidental SOS
                </button>
              </div>
            </div>
          </Card>
        ) : (
          <Card className="bg-dark-surface-container-low border-dark-outline-variant space-y-4">
            <h2 className="font-title text-title-lg text-white">One-Tap Emergency Activation</h2>
            <p className="text-body-sm text-dark-on-surface-variant">
              Starts immediately with zero delay. Family alerts use your configured server provider; direct police calls
              in India use <strong className="text-white">112</strong>. GuardX never fabricates police API dispatch.
            </p>

            <div className="space-y-2.5 text-body-sm">
              <label className="flex items-center gap-2 cursor-pointer">
                <input
                  type="checkbox"
                  checked={silentMode}
                  onChange={(e) => setSilentMode(e.target.checked)}
                  className="accent-[#A99BFF]"
                />
                <span>Silent SOS mode (no loud alarm sound)</span>
              </label>
              <label className="flex items-center gap-2 cursor-pointer">
                <input
                  type="checkbox"
                  checked={recordVideo}
                  onChange={(e) => setRecordVideo(e.target.checked)}
                  className="accent-[#A99BFF]"
                />
                <span>Start browser camera &amp; microphone recording (with permission)</span>
              </label>
              <label className="flex items-center gap-2 cursor-pointer">
                <input
                  type="checkbox"
                  checked={locationConsent}
                  onChange={(e) => setLocationConsent(e.target.checked)}
                  className="accent-[#A99BFF]"
                />
                <span>Capture current browser GPS location</span>
              </label>
              <label className="flex items-center gap-2 cursor-pointer">
                <input
                  type="checkbox"
                  checked={isSimulated}
                  onChange={(e) => setIsSimulated(e.target.checked)}
                  className="accent-[#A99BFF]"
                />
                <span>Run as safe test / drill (never sends real external SMS or emails)</span>
              </label>
            </div>

            <input
              type="text"
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder="Optional emergency context note..."
              className="w-full rounded-md border border-dark-outline-variant bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />

            <button
              type="button"
              disabled={busy}
              onClick={handleActivate}
              className="w-full py-4 rounded-xl bg-gradient-to-br from-[#FF5E6A] to-[#E0313F] text-white font-headline text-[18px] font-bold tracking-wide hover:opacity-95 disabled:opacity-60 inline-flex items-center justify-center gap-2 shadow-lg shadow-coral-red/30"
            >
              <Icon name="emergency_share" className="text-[22px]" />
              {busy ? "Activating..." : silentMode ? "Activate Silent SOS Now" : "Tap to Activate SOS Now"}
            </button>
          </Card>
        )}

        <Card className="bg-dark-surface-container-low border-dark-outline-variant space-y-3">
          <h2 className="font-title text-title-lg text-white">Emergency History ({history.length})</h2>
          {history.length === 0 ? (
            <EmptyState
              icon="history"
              title="No emergencies logged"
              description="SOS incidents created on mobile or web sync automatically to your account."
            />
          ) : (
            <div className="divide-y divide-dark-outline-variant/60">
              {history.map((item) => (
                <div key={item.id} className="py-3 flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="font-mono text-[12px] text-white">{item.id.slice(0, 8)}</span>
                      <StatusPill
                        label={item.status.toUpperCase()}
                        tone={item.status === "active" ? "emergency" : item.status === "resolved" ? "safe" : "neutral"}
                      />
                      {item.is_simulated ? <StatusPill label="TEST" tone="caution" /> : null}
                    </div>
                    <p className="text-body-sm text-dark-on-surface-variant mt-0.5">
                      {new Date(item.created_at).toLocaleString()} · {item.mode} · {item.location_label || "No GPS"}
                    </p>
                  </div>
                  <span className="text-[11px] font-mono text-soft-lavender">
                    {item.notifications.length} alert(s)
                  </span>
                </div>
              ))}
            </div>
          )}
        </Card>
      </div>
    </div>
  );
}

export default function ActiveEmergencySosPage() {
  return (
    <AuthGate title="Sign in for Emergency SOS" description="Sign in to trigger SOS alerts, record evidence, and sync incident history across mobile and web.">
      <SosContent />
    </AuthGate>
  );
}
