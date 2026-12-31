"use client";

import React from "react";
import { useRouter } from "next/navigation";
import { Icon } from "@/components/Icon";
import { cn } from "@/lib/utils";
import { useGuardX } from "@/hooks/use-guardx-context";

interface SosHoldButtonProps {
  size?: "md" | "lg";
  label?: string;
  sublabel?: string;
  onTriggered?: () => void;
}

/**
 * Immediate ONE-TAP SOS button.
 * Removes the legacy 2-second hold and countdown so a single tap activates SOS instantly.
 */
export function SosHoldButton({
  size = "lg",
  label = "SOS",
  sublabel = "Tap for help",
  onTriggered,
}: SosHoldButtonProps) {
  const router = useRouter();
  const { showToast, setSosModalOpen } = useGuardX();

  const handleActivate = () => {
    setSosModalOpen(false);
    showToast("Emergency SOS workflow initiated immediately.");
    if (onTriggered) {
      onTriggered();
    } else {
      router.push("/sos?trigger=1");
    }
  };

  const dim = size === "lg" ? "w-44 h-44" : "w-36 h-36";

  return (
    <div className="relative flex flex-col items-center justify-center">
      <div className={cn("relative flex items-center justify-center", dim)}>
        <span
          aria-hidden="true"
          className="absolute inset-0 rounded-full bg-coral-red/25 animate-ping"
          style={{ animationDuration: "2.2s" }}
        />
        <button
          type="button"
          onClick={handleActivate}
          aria-label="Tap once to immediately activate emergency SOS"
          className={cn(
            "relative z-10 w-[86%] h-[86%] rounded-full bg-gradient-to-br from-[#FF5E6A] to-[#E0313F] text-white flex flex-col items-center justify-center gap-1 select-none transition-transform duration-100 hover:scale-[1.03] active:scale-95 shadow-xl shadow-coral-red/35 border-2 border-white/30 focus:outline-none focus:ring-2 focus:ring-soft-lavender"
          )}
        >
          <Icon name="emergency_share" className="text-[32px]" />
          <span className="font-headline text-[24px] font-bold tracking-wider leading-tight">{label}</span>
          <span className="text-body-sm text-white/90">{sublabel}</span>
        </button>
      </div>
    </div>
  );
}
