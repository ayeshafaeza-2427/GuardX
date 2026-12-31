"use client";

import React, { useEffect, useState } from "react";
import Link from "next/link";
import { useParams } from "next/navigation";
import { Card, LoadingState, StatusPill } from "@/components/UiStates";
import { GuardXLogo } from "@/components/GuardXLogo";
import { Icon } from "@/components/Icon";
import { locationsApi, type BackendSharedLocationView } from "@/services/phase2-api";
import { ApiClientError } from "@/lib/api-client";

export default function SharedLocationViewerPage() {
  const params = useParams<{ token: string }>();
  const [data, setData] = useState<BackendSharedLocationView | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const token = params?.token;
    if (!token) return;
    locationsApi
      .viewShared(token)
      .then(setData)
      .catch((err) =>
        setError(err instanceof ApiClientError ? err.message : "Unable to load shared location link.")
      )
      .finally(() => setLoading(false));
  }, [params?.token]);

  if (loading) return <LoadingState label="Checking live location share..." />;

  return (
    <div className="max-w-lg mx-auto py-8 space-y-5">
      <div className="flex items-center gap-3">
        <GuardXLogo size="md" />
        <div>
          <h1 className="font-headline text-title-lg">GuardX Live Location</h1>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            Permission-based expiring location viewer
          </p>
        </div>
      </div>

      {error ? (
        <Card className="space-y-3 border-caution/50 text-center py-8">
          <Icon name="link_off" className="text-[40px] text-caution mx-auto" />
          <h2 className="font-title text-title-lg">Location Share Unavailable</h2>
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">{error}</p>
          <Link
            href="/"
            className="inline-block mt-2 px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm"
          >
            Go to GuardX
          </Link>
        </Card>
      ) : data ? (
        <Card className="space-y-4">
          <div className="flex items-center justify-between">
            <div>
              <h2 className="font-title text-title-lg">{data.shared_by}</h2>
              <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
                Shared for: {data.recipient_label}
              </p>
            </div>
            <StatusPill label="Active Share" tone="safe" icon="my_location" />
          </div>

          <div className="rounded-lg bg-light-surface-container dark:bg-dark-surface-container p-4 space-y-2 font-mono text-body-sm">
            <div className="flex justify-between">
              <span>Latitude</span>
              <span>{data.latitude !== null ? data.latitude.toFixed(6) : "Pending GPS"}</span>
            </div>
            <div className="flex justify-between">
              <span>Longitude</span>
              <span>{data.longitude !== null ? data.longitude.toFixed(6) : "Pending GPS"}</span>
            </div>
            <div className="flex justify-between">
              <span>Accuracy</span>
              <span>{data.accuracy_meters !== null ? `±${Math.round(data.accuracy_meters)}m` : "—"}</span>
            </div>
            <div className="flex justify-between">
              <span>Auto-Expires</span>
              <span>{new Date(data.expires_at).toLocaleTimeString()}</span>
            </div>
          </div>

          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
            This link stops working automatically at expiry or immediately when the sender revokes sharing.
          </p>
        </Card>
      ) : null}
    </div>
  );
}
