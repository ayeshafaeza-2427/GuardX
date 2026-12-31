---
name: "GuardX — Design System"
description: "A futuristic, high-trust personal safety and emergency response design system pairing deep midnight surfaces with electric cyan intelligence and strict semantic status color discipline."
---

## Overview

GuardX is an AI-powered personal safety, intelligent navigation, and multi-layer emergency coordination ecosystem ("Intelligence that protects"). The visual language is engineered for two opposing emotional states: calm, effortless situational awareness during daily life, and immediate, zero-friction clarity under high-stress emergencies.

The aesthetic combines **Modern Technical Minimalism** with **Subtle Glassmorphism** and **Tonal Depth**. Deep midnight-tinted surfaces eliminate glare at night while keeping critical telemetry legible. Electric cyan signals AI intelligence and active protection; emerald green confirms safe status; amber communicates caution; and emergency red is reserved strictly for active SOS and life-safety alerts. Both dark mode (primary) and light mode are supported with accessible contrast.

## Colors

The palette anchors on **Electric Cyan** (`#00E5FF`) for intelligent system telemetry, **Deep Midnight Navy** (`#0A1128`) for brand depth, **Violet** (`#7C3AED`) for AI Copilot and predictive insights, **Teal** (`#14B8A6`) for community guardian coordination, and **Emergency Red** (`#EF4444`) exclusively for critical SOS states.

- **Primary:** Electric cyan intelligence, adapting to `#006875` in light mode and `#C3F5FF` / `#00E5FF` container in dark mode for crisp WCAG AA contrast.
- **Secondary:** Deep midnight slate-navy for structured containers, navigation rails, and secondary actions.
- **Tertiary:** Violet accent for GuardX Copilot, predictive risk modeling, and digital twin insights.
- **Semantic Status:** Safe (`#10B981`), Caution (`#F59E0B`), and Emergency (`#EF4444`) are paired with icons and text labels—never used as color alone or for decorative UI.

```yaml
colors:
  electric-cyan: "#00E5FF"
  midnight-navy: "#0A1128"
  teal-accent: "#14B8A6"
  violet-accent: "#7C3AED"
  safe: "#059669"
  on-safe: "#1C1C1C"
  safe-container: "#064E3B"
  on-safe-container: "#A7F3D0"
  caution: "#F59E0B"
  on-caution: "#1A1200"
  caution-container: "#451A03"
  on-caution-container: "#FDE68A"
  emergency: "#DC2626"
  on-emergency: "#FFFFFF"
  emergency-container: "#7F1D1D"
  on-emergency-container: "#FECACA"
  light:
    primary: "#006875"
    on-primary: "#FFFFFF"
    primary-container: "#00E5FF"
    on-primary-container: "#00626E"
    secondary: "#575D78"
    on-secondary: "#FFFFFF"
    secondary-container: "#D8DEFE"
    on-secondary-container: "#5B617D"
    tertiary: "#732EE4"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#DBC7FF"
    on-tertiary-container: "#6E25DE"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#93000A"
    background: "#F3FBFC"
    on-background: "#151D1E"
    surface: "#F3FBFC"
    surface-dim: "#D4DBDD"
    surface-bright: "#F3FBFC"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#EDF5F7"
    surface-container: "#E8EFF1"
    surface-container-high: "#E2E9EB"
    surface-container-highest: "#DCE4E5"
    on-surface: "#151D1E"
    surface-variant: "#D6E5E9"
    on-surface-variant: "#3B494C"
    outline: "#6B7A7D"
    outline-variant: "#BAC9CC"
    inverse-surface: "#2A3233"
    inverse-on-surface: "#EAF2F4"
    inverse-primary: "#00DAF3"
  dark:
    primary: "#C3F5FF"
    on-primary: "#00363D"
    primary-container: "#00E5FF"
    on-primary-container: "#00626E"
    secondary: "#BFC5E4"
    on-secondary: "#292F48"
    secondary-container: "#424862"
    on-secondary-container: "#B1B7D6"
    tertiary: "#F3E8FF"
    on-tertiary: "#3F008E"
    tertiary-container: "#DBC7FF"
    on-tertiary-container: "#6E25DE"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    background: "#0D1516"
    on-background: "#DCE4E5"
    surface: "#0D1516"
    surface-dim: "#0D1516"
    surface-bright: "#333A3C"
    surface-container-lowest: "#080F11"
    surface-container-low: "#151D1E"
    surface-container: "#192122"
    surface-container-high: "#242B2D"
    surface-container-highest: "#2E3638"
    on-surface: "#DCE4E5"
    surface-variant: "#3B494C"
    on-surface-variant: "#BAC9CC"
    outline: "#849396"
    outline-variant: "#3B494C"
    inverse-surface: "#DCE4E5"
    inverse-on-surface: "#2A3233"
    inverse-primary: "#006875"
```

## Typography

GuardX pairs **Plus Jakarta Sans** for authoritative, geometric headlines with **Rubik** for calm, highly legible UI body copy under stress, and **Spline Sans Mono** for coordinates, safety scores, countdown timers, and cryptographic audit timestamps. All numeric telemetry uses `tabular-nums`.

```yaml
typography:
  display-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 44px
    fontWeight: 700
    lineHeight: 50px
    letterSpacing: -0.75px
  display-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 30px
    fontWeight: 700
    lineHeight: 36px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 34px
    fontWeight: 700
    lineHeight: 40px
    letterSpacing: -0.5px
  headline-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Rubik"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Rubik"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0.1px
  body-sm:
    fontFamily: "Rubik"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.2px
  label-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.3px
  label-sm:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.4px
  mono-md:
    fontFamily: "Spline Sans Mono"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Spline Sans Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile screens (`390px`) use a single-column fluid grid with `16px` page margins, `12px` card gutters, and a persistent bottom navigation bar with a central or floating SOS action. Desktop web screens (`1280px+`) use a collapsible `240px` left navigation rail paired with a 12-column fluid main canvas (`24px` margins, `16px` gutters) that collapses cleanly to tablet (`768px`) and mobile (`390px`) viewports. Every spacing token follows a strict `4px` / `8px` grid.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
  page-margin-desktop: 24px
```

## Elevation & Depth

Hierarchy is established through **tonal surface steps** (`surface-container-lowest` → `surface-container-low` → `surface-container` → `surface-container-high`) paired with subtle `1px` ghost borders (`outline-variant` at low opacity). Floating controls, map overlays, and bottom navigation bars use subtle frosted glassmorphism (`backdrop-blur-md`) over translucent surface containers. Avoid heavy drop shadows, neon glow blobs, and decorative gradients.

## Shapes

Cards, sheets, and interactive controls use generous, approachable corner radii (`16px` for primary cards, `12px` for nested tiles and inputs, `9999px` for status pills and the circular SOS trigger) to soften high-stakes safety interfaces without losing precision.

```yaml
rounded:
  sm: 6px
  DEFAULT: 10px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp, reassuring, and respectful of `prefers-reduced-motion`. Interactive feedback responds immediately (`100ms`), surface transitions decelerate smoothly (`240ms`), and critical SOS hold/countdown rings use deterministic linear/cubic progress without decorative looping animations. Only `transform`, `opacity`, and color properties are animated.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Calm, authoritative, transparent, and protective—never alarmist, salesy, or vague.
- **Capitalisation:** Sentence case for headings, buttons, and navigation labels; uppercase only for short micro-telemetry tags (`LIVE`, `SOS`, `VERIFIED`).
- **Terminology:** Use consistent domain terms: *Safety Score* (never "Risk Meter"), *Safety Circle* (trusted contacts), *Community Guardian* (verified helper), *GuardX Copilot* (AI assistant), and *Evidence Vault* (incident records).
- **Button labels:** Action-oriented verb phrases (*Hold 2s for SOS*, *Start Safe Route*, *Confirm Safe Arrival*, *Share Live Location*).
- **Honesty in states:** Clearly distinguish *Pending*, *Sent*, *Acknowledged*, *Failed*, and *Resolved* alerts. Never claim a response is confirmed until acknowledged. AI insights always state data freshness, confidence, and decision-support limitations.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Input Field** → `@components/input-field.html` — `input-field-text`, `input-field-icon`
