"use client";

import React, { Suspense, useState } from "react";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { GuardXLogo } from "@/components/GuardXLogo";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import { authApi } from "@/services/phase2-api";
import { ApiClientError } from "@/lib/api-client";
import { validateEmail } from "@/lib/utils";

type AuthTab = "signin" | "signup" | "forgot";

function AuthPageInner() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const { theme, toggleTheme, setUser, showToast, isAuthenticated, user, signOut } = useGuardX();
  const [tab, setTab] = useState<AuthTab>("signin");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [fullName, setFullName] = useState("");
  const [phone, setPhone] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [message, setMessage] = useState<string | null>(null);

  const nextPath = searchParams.get("next") || "/dashboard";

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setMessage(null);

    if (!validateEmail(email)) {
      setError("Please enter a valid email address.");
      return;
    }

    if (tab === "forgot") {
      setMessage(
        "Password reset emails require an external SMTP provider (configured in backend/.env). Contact your administrator during local development."
      );
      return;
    }

    if (tab === "signup" && fullName.trim().length < 2) {
      setError("Please enter your full name (minimum 2 characters).");
      return;
    }

    if (password.length < 6) {
      setError("Password must be at least 6 characters.");
      return;
    }

    setSubmitting(true);
    try {
      const res =
        tab === "signin"
          ? await authApi.login({ email: email.trim(), password })
          : await authApi.register({
              full_name: fullName.trim(),
              email: email.trim(),
              password,
              phone: phone.trim() || undefined,
            });
      setUser(res.user);
      showToast(tab === "signin" ? `Welcome back, ${res.user.full_name}.` : `Account created for ${res.user.full_name}.`);
      router.push(nextPath.startsWith("/") ? nextPath : "/dashboard");
    } catch (err) {
      if (err instanceof ApiClientError) {
        setError(err.message);
      } else {
        setError("Unable to reach the GuardX authentication server. Ensure the backend is running on port 8000.");
      }
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="min-h-screen flex items-center justify-center p-4">
      <div className="w-full max-w-md space-y-5">
        <div className="flex items-center justify-between">
          <Link href="/" className="flex items-center gap-2.5">
            <GuardXLogo size="md" />
            <div>
              <p className="font-headline text-[18px] font-bold">GuardX</p>
              <p className="text-[11px] text-light-on-surface-variant dark:text-dark-on-surface-variant">
                Intelligence that protects.
              </p>
            </div>
          </Link>
          <button
            type="button"
            onClick={toggleTheme}
            className="w-9 h-9 rounded-full border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-high dark:bg-dark-surface-container-high flex items-center justify-center"
            aria-label="Toggle theme"
          >
            <Icon name={theme === "dark" ? "light_mode" : "dark_mode"} className="text-[18px]" />
          </button>
        </div>

        <div className="rounded-xl border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest dark:bg-dark-surface-container-low p-6 space-y-5">
          <div>
            <h1 className="font-headline text-headline-md">Secure Access</h1>
            <p className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant mt-0.5">
              Real server-verified sessions with revocable JWT tokens.
            </p>
          </div>

          {isAuthenticated && user ? (
            <div className="rounded-lg border border-safe/40 bg-safe-container/30 p-4 space-y-3">
              <p className="text-body-sm">
                Signed in as <strong>{user.full_name}</strong> ({user.email})
              </p>
              <div className="flex gap-2">
                <Link
                  href="/dashboard"
                  className="flex-1 text-center py-2 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-sm"
                >
                  Open Dashboard
                </Link>
                <button
                  type="button"
                  onClick={signOut}
                  className="px-4 py-2 rounded-md border border-light-outline-variant dark:border-dark-outline-variant font-label text-label-sm hover:border-emergency hover:text-emergency"
                >
                  Sign Out
                </button>
              </div>
            </div>
          ) : null}

          <div className="grid grid-cols-2 gap-1 p-1 rounded-md bg-light-surface-container dark:bg-dark-surface-container">
            {[
              { id: "signin", label: "Sign In" },
              { id: "signup", label: "Create Account" },
            ].map((t) => (
              <button
                key={t.id}
                type="button"
                onClick={() => {
                  setTab(t.id as AuthTab);
                  setError(null);
                  setMessage(null);
                }}
                className={`rounded py-1.5 font-label text-label-sm transition-colors ${
                  tab === t.id
                    ? "bg-electric-cyan text-midnight-navy"
                    : "text-light-on-surface-variant dark:text-dark-on-surface-variant"
                }`}
              >
                {t.label}
              </button>
            ))}
          </div>

          <form onSubmit={handleSubmit} className="space-y-3.5" noValidate>
            {tab === "signup" ? (
              <>
                <div>
                  <label className="block text-label-sm font-label mb-1">Full Name</label>
                  <input
                    type="text"
                    value={fullName}
                    onChange={(e) => setFullName(e.target.value)}
                    placeholder="Maya Chen"
                    autoComplete="name"
                    className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-md focus:outline-none focus:border-electric-cyan"
                  />
                </div>
                <div>
                  <label className="block text-label-sm font-label mb-1">Phone (optional)</label>
                  <input
                    type="tel"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    placeholder="+1 (415) 555-0100"
                    autoComplete="tel"
                    className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-md focus:outline-none focus:border-electric-cyan"
                  />
                </div>
              </>
            ) : null}

            <div>
              <label className="block text-label-sm font-label mb-1">Email Address</label>
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="you@example.com"
                autoComplete="email"
                className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-md focus:outline-none focus:border-electric-cyan"
              />
            </div>

            {tab !== "forgot" ? (
              <div>
                <label className="block text-label-sm font-label mb-1">Password</label>
                <input
                  type="password"
                  value={password}
                  onChange={(e) => setPassword(e.target.value)}
                  placeholder="Minimum 6 characters"
                  autoComplete={tab === "signin" ? "current-password" : "new-password"}
                  className="w-full rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-lowest px-3 py-2 text-body-md focus:outline-none focus:border-electric-cyan"
                />
              </div>
            ) : null}

            {error ? (
              <p className="text-body-sm text-emergency flex items-start gap-1.5">
                <Icon name="error" className="text-[16px] shrink-0 mt-0.5" />
                <span>{error}</span>
              </p>
            ) : null}
            {message ? (
              <p className="text-body-sm text-caution flex items-start gap-1.5">
                <Icon name="info" className="text-[16px] shrink-0 mt-0.5" />
                <span>{message}</span>
              </p>
            ) : null}

            <button
              type="submit"
              disabled={submitting}
              className="w-full py-2.5 rounded-md bg-electric-cyan text-midnight-navy font-label text-label-lg hover:opacity-90 disabled:opacity-60 transition-opacity"
            >
              {submitting
                ? "Please wait..."
                : tab === "signin"
                  ? "Sign In"
                  : tab === "signup"
                    ? "Create Account"
                    : "Request Reset Info"}
            </button>
          </form>

          <div className="flex items-center justify-between text-body-sm pt-2 border-t border-light-outline-variant/60 dark:border-dark-outline-variant/60">
            <button
              type="button"
              onClick={() => {
                setTab("forgot");
                setError(null);
                setMessage(null);
              }}
              className="text-light-primary dark:text-electric-cyan hover:underline"
            >
              Forgot password?
            </button>
            <Link
              href="/onboarding"
              className="text-light-on-surface-variant dark:text-dark-on-surface-variant hover:text-electric-cyan"
            >
              Onboarding
            </Link>
          </div>
        </div>
      </div>
    </div>
  );
}

export default function AuthPage() {
  return (
    <Suspense fallback={<div className="min-h-screen flex items-center justify-center">Loading...</div>}>
      <AuthPageInner />
    </Suspense>
  );
}
