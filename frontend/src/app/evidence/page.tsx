"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { evidenceApi, type VaultRecord } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";

function EvidenceContent() {
  const { showToast } = useGuardX();
  const [records, setRecords] = useState<VaultRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [title, setTitle] = useState("");
  const [mediaType, setMediaType] = useState("note");
  const [notes, setNotes] = useState("");
  const [file, setFile] = useState<File | null>(null);
  const [uploading, setUploading] = useState(false);

  const loadRecords = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const list = await evidenceApi.list();
      setRecords(list);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load Evidence Vault.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadRecords();
  }, [loadRecords]);

  const handleUpload = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !file) {
      showToast("Provide a record title and select a file.");
      return;
    }
    setUploading(true);
    try {
      const fd = new FormData();
      fd.append("title", title.trim());
      fd.append("media_type", mediaType);
      fd.append("notes", notes.trim());
      fd.append("file", file);
      const created = await evidenceApi.upload(fd);
      setRecords((prev) => [created, ...prev]);
      setTitle("");
      setNotes("");
      setFile(null);
      showToast("Evidence uploaded privately with SHA-256 checksum.");
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Upload failed.");
    } finally {
      setUploading(false);
    }
  };

  const handleDownload = async (rec: VaultRecord) => {
    try {
      await evidenceApi.downloadBlob(rec.id, rec.original_filename);
      showToast(`Downloaded ${rec.original_filename}.`);
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Download failed.");
    }
  };

  const handleDelete = async (rec: VaultRecord) => {
    try {
      await evidenceApi.remove(rec.id);
      setRecords((prev) => prev.filter((r) => r.id !== rec.id));
      showToast("Evidence record and stored file deleted.");
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Delete failed.");
    }
  };

  if (loading) return <LoadingState label="Loading private Evidence Vault..." />;
  if (error) return <ErrorState description={error} onRetry={loadRecords} />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Emergency Evidence Vault"
        subtitle="Owner-only private uploads with SHA-256 integrity hashes (no public file URLs)"
        right={<StatusPill label="Owner-Only Access" tone="safe" icon="lock" />}
      />

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-gutter-lg">
        <Card className="xl:col-span-5 space-y-4 h-fit">
          <h2 className="font-title text-title-lg">Upload Evidence File</h2>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            Allowed: audio, images, video, PDF, plain text, JSON (max 25 MB). Stored outside public web roots; downloads require
            your authenticated token.
          </p>
          <form onSubmit={handleUpload} className="space-y-3">
            <input
              type="text"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="Evidence title *"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <select
              value={mediaType}
              onChange={(e) => setMediaType(e.target.value)}
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            >
              <option value="note">Note / Text</option>
              <option value="photo">Photo</option>
              <option value="audio">Audio</option>
              <option value="telemetry">Telemetry JSON</option>
              <option value="document">Document (PDF)</option>
            </select>
            <input
              type="file"
              onChange={(e) => setFile(e.target.files?.[0] || null)}
              className="w-full text-body-sm file:mr-3 file:py-1.5 file:px-3 file:rounded-md file:border-0 file:bg-electric-cyan file:text-midnight-navy file:font-label"
            />
            <textarea
              rows={2}
              value={notes}
              onChange={(e) => setNotes(e.target.value)}
              placeholder="Context notes (optional)"
              className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <button
              type="submit"
              disabled={uploading}
              className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 disabled:opacity-60"
            >
              {uploading ? "Uploading securely..." : "Upload to Private Vault"}
            </button>
          </form>
        </Card>

        <div className="xl:col-span-7 space-y-3">
          <h2 className="font-title text-title-lg">Stored Records ({records.length})</h2>
          {records.length === 0 ? (
            <EmptyState
              icon="lock"
              title="Your Evidence Vault is empty"
              description="Upload photos, audio clips, PDFs, or text notes to keep tamper-evident private records."
            />
          ) : (
            records.map((rec) => (
              <Card key={rec.id} className="space-y-3">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div>
                    <h3 className="font-title text-title-md">{rec.title}</h3>
                    <p className="text-[12px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                      {rec.original_filename} · {(rec.size_bytes / 1024).toFixed(1)} KB · {rec.media_type}
                    </p>
                    <p className="text-[11px] font-mono text-teal-accent mt-0.5 break-all">
                      SHA-256: {rec.sha256_hash.slice(0, 24)}…
                    </p>
                  </div>
                  <StatusPill label={rec.is_encrypted ? "Encrypted" : "Private Disk"} tone="cyan" icon="verified_user" />
                </div>
                {rec.notes ? <p className="text-body-sm">{rec.notes}</p> : null}
                <p className="text-[11px] font-mono text-light-on-surface-variant dark:text-dark-on-surface-variant">
                  Uploaded: {new Date(rec.created_at).toLocaleString()}
                </p>
                <div className="flex flex-wrap gap-2">
                  <button
                    type="button"
                    onClick={() => handleDownload(rec)}
                    className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm inline-flex items-center gap-1.5"
                  >
                    <Icon name="download" className="text-[16px]" />
                    Download
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDelete(rec)}
                    className="px-4 py-2 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-emergency hover:text-emergency"
                  >
                    Delete Permanently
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

export default function EvidenceVaultPage() {
  return (
    <AuthGate title="Sign in to open Evidence Vault" description="Your uploaded evidence files are strictly private and owner-only.">
      <EvidenceContent />
    </AuthGate>
  );
}
