import React from "react";
import { cn } from "@/lib/utils";

interface GuardXLogoProps {
  size?: "sm" | "md" | "lg";
  className?: string;
}

export function GuardXLogo({ size = "md", className }: GuardXLogoProps) {
  const boxClass =
    size === "lg"
      ? "w-16 h-16 rounded-2xl border-2"
      : size === "sm"
        ? "w-8 h-8 rounded-md border"
        : "w-9 h-9 rounded-md border";

  const svgSize = size === "lg" ? 36 : size === "sm" ? 18 : 22;

  return (
    <div
      className={cn(
        boxClass,
        "bg-midnight-navy border-electric-cyan/40 flex items-center justify-center shrink-0",
        className
      )}
      aria-hidden="true"
    >
      <svg width={svgSize} height={svgSize} viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
        <path
          d="M12 2L4 5.5V11.5C4 16.8 7.4 21.6 12 23C16.6 21.6 20 16.8 20 11.5V5.5L12 2Z"
          stroke="#00E5FF"
          strokeWidth="1.8"
          strokeLinejoin="round"
        />
        <path d="M9.5 9.5L14.5 14.5M14.5 9.5L9.5 14.5" stroke="#00E5FF" strokeWidth="1.8" strokeLinecap="round" />
      </svg>
    </div>
  );
}
