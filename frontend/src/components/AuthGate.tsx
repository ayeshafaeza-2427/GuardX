"use client";

import React from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useGuardX } from "@/hooks/use-guardx-context";
import { LoadingState } from "@/components/UiStates";
import { Icon } from "@/components/Icon";

export function AuthGate({
  children,
  title = "Sign in required",
  description = "This GuardX module stores your personal safety data securely on the backend. Please sign in or create an account to continue.",
}: {
  children: React.ReactNode;
  title?: string;
  description?: string;
}) {
  const pathname = usePathname();
  const { isAuthenticated, authLoading } = useGuardX();

  if (authLoading) {
    return <LoadingState label="Verifying secure GuardX session..." />;
  }

  if (!isAuthenticated) {
    const nextParam = encodeURIComponent(pathname || "/dashboard");
    return (
      <div className="max-w-lg mx-auto my-12 rounded-xl border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest dark:bg-dark-surface-container-low p-8 text-center space-y-4">
        <div className="w-14 h-14 mx-auto rounded-2xl bg-midnight-navy border border-electric-cyan/40 flex items-center justify-center">
          <Icon name="lock" className="text-[28px] text-electric-cyan" />
        </div>
        <h1 className="font-headline text-headline-md">{title}</h1>
        <p className="text-body-md text-light-on-surface-variant dark:text-dark-on-surface-variant">{description}</p>
        <div className="flex flex-wrap justify-center gap-3 pt-2">
          <Link
            href={`/auth?next=${nextParam}`}
            className="px-5 py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-md hover:opacity-90"
          >
            Sign In / Create Account
          </Link>
          <Link
            href="/"
            className="px-5 py-2.5 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-md hover:border-electric-cyan"
          >
            Back to Overview
          </Link>
        </div>
      </div>
    );
  }

  return <>{children}</>;
}
