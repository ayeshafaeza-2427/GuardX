"use client";

import React, { useCallback, useEffect, useState } from "react";
import { AuthGate } from "@/components/AuthGate";
import { Card, EmptyState, ErrorState, LoadingState, PageHeader, StatusPill } from "@/components/UiStates";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { familyApi, type FamilyCircleRecord } from "@/services/phase3-api";
import { ApiClientError } from "@/lib/api-client";

function FamilyContent() {
  const { user, showToast } = useGuardX();
  const [circles, setCircles] = useState<FamilyCircleRecord[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [groupName, setGroupName] = useState("");
  const [groupType, setGroupType] = useState("family");
  const [inviteCode, setInviteCode] = useState("");
  const [inviteEmail, setInviteEmail] = useState<Record<string, string>>({});

  const loadCircles = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const list = await familyApi.list();
      setCircles(list);
    } catch (err) {
      setError(err instanceof ApiClientError ? err.message : "Failed to load family groups.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadCircles();
  }, [loadCircles]);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!groupName.trim()) return;
    try {
      const created = await familyApi.create({ name: groupName.trim(), circle_type: groupType });
      setCircles((prev) => [created, ...prev]);
      setGroupName("");
      showToast(`Created "${created.name}". Members are integrated with SOS Layer 2 alerts.`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to create group.");
    }
  };

  const handleJoin = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!inviteCode.trim()) return;
    try {
      const joined = await familyApi.join(inviteCode.trim());
      setInviteCode("");
      setCircles((prev) => [joined, ...prev.filter((c) => c.id !== joined.id)]);
      showToast(`Joined "${joined.name}".`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Invalid or expired invite code.");
    }
  };

  const handleInvite = async (circleId: string) => {
    const email = (inviteEmail[circleId] || "").trim();
    if (!email) {
      showToast("Enter the invitee's email address.");
      return;
    }
    try {
      const res = await familyApi.invite(circleId, email);
      setInviteEmail((prev) => ({ ...prev, [circleId]: "" }));
      showToast(`Invite code created: ${res.invite_code} (share directly with ${res.invitee_email}).`);
      loadCircles();
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to create invite.");
    }
  };

  const handleToggleLocation = async (circleId: string, current: boolean) => {
    try {
      const upd = await familyApi.setLocationPermission(circleId, !current);
      setCircles((prev) => prev.map((c) => (c.id === circleId ? upd : c)));
      showToast(`Live location sharing with group ${!current ? "enabled" : "disabled"}.`);
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to update permission.");
    }
  };

  const handleRemove = async (circleId: string, memberUserId: string) => {
    try {
      await familyApi.removeMember(circleId, memberUserId);
      showToast("Member removed.");
      loadCircles();
    } catch (err) {
      showToast(err instanceof ApiClientError ? err.message : "Failed to remove member.");
    }
  };

  if (loading) return <LoadingState label="Loading Family Safety Groups..." />;
  if (error) return <ErrorState description={error} onRetry={loadCircles} />;

  return (
    <div className="space-y-gutter-lg">
      <PageHeader
        title="Family Safety Groups"
        subtitle="Create groups, invite members, control location sharing consent, and integrate with SOS Layer 2"
      />

      <div className="grid grid-cols-1 md:grid-cols-2 gap-gutter-lg">
        <Card className="space-y-3">
          <h2 className="font-title text-title-md">Create Safety Group</h2>
          <form onSubmit={handleCreate} className="flex flex-wrap gap-2">
            <input
              type="text"
              value={groupName}
              onChange={(e) => setGroupName(e.target.value)}
              placeholder="e.g., Chen Family"
              className="flex-1 min-w-[160px] rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            />
            <select
              value={groupType}
              onChange={(e) => setGroupType(e.target.value)}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-sm"
            >
              <option value="family">Family</option>
              <option value="campus">Campus</option>
              <option value="friends">Friends</option>
              <option value="travel">Travel</option>
            </select>
            <button type="submit" className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm">
              Create
            </button>
          </form>
        </Card>

        <Card className="space-y-3">
          <h2 className="font-title text-title-md">Join with Invite Code</h2>
          <form onSubmit={handleJoin} className="flex gap-2">
            <input
              type="text"
              value={inviteCode}
              onChange={(e) => setInviteCode(e.target.value)}
              placeholder="e.g., GX-A1B2C3D4"
              className="flex-1 rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 font-mono text-body-sm"
            />
            <button type="submit" className="px-4 py-2 rounded-md bg-violet-accent text-white font-label text-label-sm">
              Join
            </button>
          </form>
        </Card>
      </div>

      {circles.length === 0 ? (
        <EmptyState
          icon="family_restroom"
          title="No family safety groups yet"
          description="Create a group above or enter an invite code to link with trusted members."
        />
      ) : (
        <div className="space-y-4">
          {circles.map((circle) => {
            const myMem = circle.members.find((m) => m.user_id === user?.id);
            return (
              <Card key={circle.id} className="space-y-4">
                <div className="flex flex-wrap items-start justify-between gap-2">
                  <div>
                    <h2 className="font-title text-title-lg">{circle.name}</h2>
                    <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant capitalize">
                      {circle.circle_type} group · {circle.members.length} member(s)
                    </p>
                  </div>
                  {myMem ? (
                    <label className="inline-flex items-center gap-2 text-body-sm rounded-full border border-light-outline-variant dark:border-dark-outline-variant px-3 py-1.5 cursor-pointer">
                      <input
                        type="checkbox"
                        checked={myMem.share_live_location}
                        onChange={() => handleToggleLocation(circle.id, myMem.share_live_location)}
                        className="accent-[#00E5FF]"
                      />
                      Share my live location on SOS
                    </label>
                  ) : null}
                </div>

                <div className="divide-y divide-light-outline-variant/60 dark:divide-dark-outline-variant/60">
                  {circle.members.map((m) => (
                    <div key={m.id} className="py-2.5 flex flex-wrap items-center justify-between gap-2 text-body-sm">
                      <div>
                        <p className="font-label text-label-md">
                          {m.full_name} {m.user_id === user?.id ? "(You)" : ""}
                        </p>
                        <p className="text-[12px] text-light-on-surface-variant dark:text-dark-on-surface-variant">
                          {m.email} · {m.member_role}
                        </p>
                      </div>
                      <div className="flex items-center gap-2">
                        <StatusPill
                          label={m.share_live_location ? "GPS Consent ON" : "GPS Private"}
                          tone={m.share_live_location ? "safe" : "neutral"}
                        />
                        {(circle.owner_id === user?.id || m.user_id === user?.id) ? (
                          <button
                            type="button"
                            onClick={() => handleRemove(circle.id, m.user_id)}
                            className="p-1 text-light-on-surface-variant hover:text-emergency"
                            aria-label="Remove member"
                          >
                            <Icon name="person_remove" className="text-[18px]" />
                          </button>
                        ) : null}
                      </div>
                    </div>
                  ))}
                </div>

                {circle.owner_id === user?.id ? (
                  <div className="pt-2 border-t border-light-outline-variant/60 dark:border-dark-outline-variant/60 space-y-2">
                    <div className="flex flex-wrap gap-2">
                      <input
                        type="email"
                        value={inviteEmail[circle.id] || ""}
                        onChange={(e) => setInviteEmail((prev) => ({ ...prev, [circle.id]: e.target.value }))}
                        placeholder="Invite member by email..."
                        className="flex-1 min-w-[200px] rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-1.5 text-body-sm"
                      />
                      <button
                        type="button"
                        onClick={() => handleInvite(circle.id)}
                        className="px-4 py-1.5 rounded-md border border-electric-cyan text-light-primary dark:text-electric-cyan font-label text-label-sm"
                      >
                        Generate Invite Code
                      </button>
                    </div>
                    {circle.pending_invites.length > 0 ? (
                      <div className="flex flex-wrap gap-2">
                        {circle.pending_invites.map((inv) => (
                          <span
                            key={inv.id}
                            className="rounded bg-light-surface-container dark:bg-dark-surface-container px-2.5 py-1 text-[11px] font-mono"
                          >
                            {inv.invitee_email}: <strong>{inv.invite_code}</strong>
                          </span>
                        ))}
                      </div>
                    ) : null}
                  </div>
                ) : null}
              </Card>
            );
          })}
        </div>
      )}
    </div>
  );
}

export default function FamilySafetyDashboardPage() {
  return (
    <AuthGate title="Sign in to access Family Safety Groups" description="Group memberships, invites, and consent-based location permissions require authentication.">
      <FamilyContent />
    </AuthGate>
  );
}
