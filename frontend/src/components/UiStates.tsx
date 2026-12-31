import React from "react";
import { cn } from "@/lib/utils";
import { Icon } from "@/components/Icon";

export function StatusPill({
  label,
  tone = "neutral",
  icon,
  className,
}: {
  label: string;
  tone?: "safe" | "caution" | "emergency" | "cyan" | "violet" | "neutral";
  icon?: string;
  className?: string;
}) {
  const toneClasses: Record<string, string> = {
    safe: "bg-safe-container/60 text-on-safe-container border-safe/40",
    caution: "bg-caution-container/60 text-on-caution-container border-caution/40",
    emergency: "bg-emergency text-on-emergency border-emergency",
    cyan: "bg-electric-cyan/15 text-light-primary dark:text-electric-cyan border-electric-cyan/40",
    violet: "bg-violet-accent/20 text-light-tertiary dark:text-dark-tertiary border-violet-accent/40",
    neutral:
      "bg-light-surface-container-high dark:bg-dark-surface-container-high text-light-on-surface-variant dark:text-dark-on-surface-variant border-light-outline-variant dark:border-dark-outline-variant",
  };

  return (
    <span
      className={cn(
        "inline-flex items-center gap-1.5 rounded-full border px-2.5 py-1 text-label-sm font-label whitespace-nowrap",
        toneClasses[tone],
        className
      )}
    >
      {icon ? <Icon name={icon} className="text-[14px]" /> : null}
      {label}
    </span>
  );
}

export function Card({
  children,
  className,
}: {
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <div
      className={cn(
        "rounded-lg border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest dark:bg-dark-surface-container-low p-gutter-lg",
        className
      )}
    >
      {children}
    </div>
  );
}

export function PageHeader({
  title,
  subtitle,
  right,
}: {
  title: string;
  subtitle?: string;
  right?: React.ReactNode;
}) {
  return (
    <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-gutter-md mb-gutter-lg">
      <div>
        <h1 className="font-headline text-headline-lg-mobile lg:text-[26px] lg:leading-[32px] text-light-on-surface dark:text-dark-on-surface tracking-tight">
          {title}
        </h1>
        {subtitle ? (
          <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant mt-0.5">
            {subtitle}
          </p>
        ) : null}
      </div>
      {right ? <div className="flex flex-wrap items-center gap-gutter-sm">{right}</div> : null}
    </div>
  );
}

export function LoadingState({ label = "Loading GuardX telemetry..." }: { label?: string }) {
  return (
    <div className="rounded-lg border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-low p-8 flex flex-col items-center justify-center gap-3 text-center">
      <div className="w-8 h-8 rounded-full border-2 border-electric-cyan/30 border-t-electric-cyan animate-spin" />
      <p className="text-body-md text-light-on-surface-variant dark:text-dark-on-surface-variant">{label}</p>
    </div>
  );
}

export function EmptyState({
  icon = "inbox",
  title,
  description,
  action,
}: {
  icon?: string;
  title: string;
  description: string;
  action?: React.ReactNode;
}) {
  return (
    <div className="rounded-lg border border-dashed border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low/50 dark:bg-dark-surface-container-low/50 p-8 flex flex-col items-center justify-center gap-3 text-center">
      <Icon name={icon} className="text-[36px] text-light-on-surface-variant dark:text-dark-on-surface-variant" />
      <h3 className="font-title text-title-md text-light-on-surface dark:text-dark-on-surface">{title}</h3>
      <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant max-w-md">
        {description}
      </p>
      {action}
    </div>
  );
}

export function ErrorState({
  title = "Unable to load data",
  description,
  onRetry,
}: {
  title?: string;
  description: string;
  onRetry?: () => void;
}) {
  return (
    <div className="rounded-lg border border-emergency/40 bg-emergency-container/20 p-6 flex flex-col items-center justify-center gap-3 text-center">
      <Icon name="error" className="text-[32px] text-emergency" />
      <h3 className="font-title text-title-md text-light-on-surface dark:text-dark-on-surface">{title}</h3>
      <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant max-w-md">
        {description}
      </p>
      {onRetry ? (
        <button
          type="button"
          onClick={onRetry}
          className="px-4 py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90 transition-opacity"
        >
          Retry
        </button>
      ) : null}
    </div>
  );
}

export function DemoDisclaimerBanner({ text }: { text?: string }) {
  return (
    <div className="rounded-md border border-electric-cyan/30 bg-electric-cyan/5 px-3 py-2 flex items-start gap-2 text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant">
      <Icon name="info" className="text-[16px] text-light-primary dark:text-electric-cyan shrink-0 mt-0.5" />
      <span>
        {text ||
          "Demonstration mode active (Phase 1). Simulated safety scores, telemetry, and alerts are clearly labeled and do not contact real emergency services."}
      </span>
    </div>
  );
}
