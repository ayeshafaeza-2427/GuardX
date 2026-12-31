"use client";

import React, { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { GuardXLogo } from "@/components/GuardXLogo";
import { Icon } from "@/components/Icon";
import { useGuardX } from "@/hooks/use-guardx-context";
import type { LanguageCode } from "@/types/guardx";

const SLIDES = [
  {
    id: "welcome",
    title: "GuardX",
    tagline: "Intelligence that protects.",
    description:
      "AI-powered personal safety, multi-layer emergency response, safest-route navigation, and community guardian coordination.",
    icon: "shield",
  },
  {
    id: "circle",
    title: "Build your Safety Circle",
    tagline: "Multi-layer protection when it matters.",
    description:
      "Connect trusted contacts, family groups, and verified Community Guardians with consent-based live location sharing and SMS fallback.",
    icon: "groups",
  },
  {
    id: "monitoring",
    title: "Location & AI Monitoring",
    tagline: "Explainable situational awareness.",
    description:
      "Compare well-lit routes, track live check-ins, and review Safety Digital Twin predictions—always transparent about data confidence.",
    icon: "psychology",
  },
  {
    id: "medical",
    title: "Emergency Medical Card",
    tagline: "Offline-ready life-safety details.",
    description:
      "Store blood type, allergies, and rescue instructions locally with explicit sharing consent and an instant Emergency QR Card.",
    icon: "medical_information",
  },
];

export default function OnboardingPage() {
  const router = useRouter();
  const { theme, toggleTheme, language, setLanguage } = useGuardX();
  const [step, setStep] = useState(0);
  const current = SLIDES[step];

  return (
    <div className="min-h-screen flex flex-col justify-between p-6 max-w-md mx-auto">
      {/* Top Bar */}
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-1.5" aria-label="Onboarding progress">
          {SLIDES.map((s, idx) => (
            <button
              key={s.id}
              type="button"
              onClick={() => setStep(idx)}
              className={`h-1.5 rounded-full transition-all ${
                idx === step ? "w-7 bg-electric-cyan" : "w-2 bg-light-outline-variant dark:bg-dark-surface-variant"
              }`}
              aria-label={`Go to slide ${idx + 1}`}
            />
          ))}
        </div>

        <div className="flex items-center gap-3">
          <button
            type="button"
            onClick={toggleTheme}
            className="w-9 h-9 rounded-full border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-high dark:bg-dark-surface-container-high flex items-center justify-center"
            aria-label="Toggle theme"
          >
            <Icon name={theme === "dark" ? "light_mode" : "dark_mode"} className="text-[18px]" />
          </button>
          <Link href="/" className="font-label text-label-md text-light-primary dark:text-electric-cyan hover:underline">
            Skip
          </Link>
        </div>
      </div>

      {/* Main Content */}
      <div className="flex-1 flex flex-col items-center justify-center text-center py-10 gap-5">
        {step === 0 ? (
          <GuardXLogo size="lg" />
        ) : (
          <div className="w-16 h-16 rounded-2xl bg-electric-cyan/10 border border-electric-cyan/40 flex items-center justify-center">
            <Icon name={current.icon} className="text-[36px] text-electric-cyan" />
          </div>
        )}

        <div className="space-y-2">
          <h1 className="font-headline text-display-lg-mobile">{current.title}</h1>
          <p className="font-title text-title-md text-light-primary dark:text-electric-cyan">{current.tagline}</p>
          <p className="text-body-md text-light-on-surface-variant dark:text-dark-on-surface-variant max-w-sm mx-auto">
            {current.description}
          </p>
        </div>

        {step === 0 ? (
          <div className="w-full mt-2 rounded-lg border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-lowest dark:bg-dark-surface-container-low px-4 py-3 flex items-center justify-between gap-3">
            <span className="inline-flex items-center gap-2 text-body-md">
              <Icon name="translate" className="text-[20px] text-electric-cyan" />
              Emergency Language
            </span>
            <select
              value={language}
              onChange={(e) => setLanguage(e.target.value as LanguageCode)}
              className="rounded-md border border-light-outline-variant dark:border-dark-outline-variant bg-light-surface-container-low dark:bg-dark-surface-container-high px-2.5 py-1.5 text-body-sm focus:outline-none focus:border-electric-cyan"
            >
              <option value="en">English</option>
              <option value="hi">हिन्दी (Hindi)</option>
              <option value="te">తెలుగు (Telugu)</option>
              <option value="ur">اردو (Urdu)</option>
            </select>
          </div>
        ) : null}
      </div>

      {/* Bottom Actions */}
      <div className="space-y-3">
        <button
          type="button"
          onClick={() => {
            if (step < SLIDES.length - 1) {
              setStep(step + 1);
            } else {
              router.push("/dashboard");
            }
          }}
          className="w-full py-3.5 rounded-xl bg-electric-cyan text-midnight-navy font-label text-label-lg hover:opacity-90 transition-opacity inline-flex items-center justify-center gap-2"
        >
          <span>{step === SLIDES.length - 1 ? "Launch GuardX Dashboard" : "Get Started"}</span>
          <Icon name="arrow_forward" className="text-[18px]" />
        </button>

        <div className="text-center">
          <Link
            href="/auth"
            className="text-body-sm text-light-on-surface-variant dark:text-dark-on-surface-variant hover:text-electric-cyan"
          >
            Already have an account? <span className="font-label text-light-on-surface dark:text-dark-on-surface">Sign In</span>
          </Link>
        </div>
      </div>
    </div>
  );
}
