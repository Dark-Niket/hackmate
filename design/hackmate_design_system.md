---
name: "HackMate Design System"
description: "A crisp, architectural developer workspace design system built for high-stakes hackathon coordination across mobile and desktop."
---

## Overview

HackMate is a cross-platform hackathon workspace for student builders and small technical teams (2–6 people) coordinating deadlines, deliverables, sequential and parallel task dependencies, peer reviews, handoffs, and GitHub repository activity.

The design system embodies **Technical Precision & Calm Focus**. It avoids decorative effects, glassmorphism, neon glows, and generic SaaS templates. Hierarchy is established through deliberate typography, tabular alignment, crisp 1px hairline borders, and restrained tonal surface steps. Light mode uses crisp alabaster surfaces (`#FAF8FF` / `#FFFFFF`) with deep ink text (`#1A1B23`), while dark mode uses deep obsidian neutrals (`#11131B` / `#1A1B23`)—never pure `#000000`—paired with a focused Cobalt (`#0037B0` / `#B7C4FF`) primary accent and strict semantic status colors.

**Brand Mark Direction:** A geometric bracket-and-node mark (`[·→·]`) representing linked deliverables and team handoffs—simple, ownable, and technical, avoiding generic trophies or robot mascots.

## Colors

The palette pairs a focused **Cobalt** primary for primary actions and active navigation with **Amber** secondary highlights for urgent deadlines and handoff cues. Semantic status tokens (`success`, `warning`, `danger`, `blocked`, `info`) are reserved strictly for state communication—never decoration—and are always paired with an icon or text label.

```yaml
colors:
  light:
    primary: "#0037B0"
    on-primary: "#FFFFFF"
    primary-container: "#DCE1FF"
    on-primary-container: "#001551"
    secondary: "#9B4500"
    on-secondary: "#FFFFFF"
    secondary-container: "#FFDBCA"
    on-secondary-container: "#331200"
    tertiary: "#7F2500"
    on-tertiary: "#FFFFFF"
    tertiary-container: "#FFDBCF"
    on-tertiary-container: "#390C00"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    error-container: "#FFDAD6"
    on-error-container: "#410002"
    success: "#146C43"
    on-success: "#FFFFFF"
    success-container: "#D1F4E0"
    on-success-container: "#083B22"
    warning: "#92400E"
    on-warning: "#FFFFFF"
    warning-container: "#FEF3C7"
    on-warning-container: "#451A03"
    blocked: "#4B5563"
    on-blocked: "#FFFFFF"
    blocked-container: "#E5E7EB"
    on-blocked-container: "#1F2937"
    info: "#1E40AF"
    on-info: "#FFFFFF"
    info-container: "#DBEAFE"
    on-info-container: "#1E3A8A"
    background: "#FAF8FF"
    on-background: "#1A1B23"
    surface: "#FAF8FF"
    surface-dim: "#D9D9E5"
    surface-bright: "#FFFFFF"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#F3F2FE"
    surface-container: "#EDEDF9"
    surface-container-high: "#E8E7F3"
    surface-container-highest: "#E2E1ED"
    on-surface: "#1A1B23"
    surface-variant: "#E0E1F4"
    on-surface-variant: "#434655"
    outline: "#747686"
    outline-variant: "#C4C5D7"
    inverse-surface: "#2E3039"
    inverse-on-surface: "#F0F0FB"
    inverse-primary: "#B7C4FF"
  dark:
    primary: "#B7C4FF"
    on-primary: "#002682"
    primary-container: "#1D4ED8"
    on-primary-container: "#EFEFFF"
    secondary: "#FFB68E"
    on-secondary: "#532200"
    secondary-container: "#763300"
    on-secondary-container: "#FFEDE5"
    tertiary: "#FFB59C"
    on-tertiary: "#5C1900"
    tertiary-container: "#832700"
    on-tertiary-container: "#FFEDE8"
    error: "#FFB4AB"
    on-error: "#690005"
    error-container: "#93000A"
    on-error-container: "#FFDAD6"
    success: "#6EE7B7"
    on-success: "#064E3B"
    success-container: "#065F46"
    on-success-container: "#D1FAE5"
    warning: "#FCD34D"
    on-warning: "#451A03"
    warning-container: "#78350F"
    on-warning-container: "#FEF3C7"
    blocked: "#9CA3AF"
    on-blocked: "#111827"
    blocked-container: "#374151"
    on-blocked-container: "#F3F4F6"
    info: "#93C5FD"
    on-info: "#1E3A8A"
    info-container: "#1E40AF"
    on-info-container: "#DBEAFE"
    background: "#11131B"
    on-background: "#E2E1ED"
    surface: "#11131B"
    surface-dim: "#0C0E16"
    surface-bright: "#373942"
    surface-container-lowest: "#0C0E16"
    surface-container-low: "#1A1B23"
    surface-container: "#1E1F27"
    surface-container-high: "#282932"
    surface-container-highest: "#33343D"
    on-surface: "#E2E1ED"
    surface-variant: "#434655"
    on-surface-variant: "#C4C5D7"
    outline: "#8E90A0"
    outline-variant: "#434655"
    inverse-surface: "#E2E1ED"
    inverse-on-surface: "#2E3039"
    inverse-primary: "#2151DA"
```

## Typography

A three-role technical type system: **Plus Jakarta Sans** for crisp headings and display countdowns, **IBM Plex Sans** for dense, scannable UI and task copy, and **IBM Plex Mono** for Git branches, PR numbers, commit hashes, exact deadlines, and countdown timers (`tabular-nums`).

```yaml
typography:
  display-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.75px
  display-lg-mobile:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.5px
  headline-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 26px
    fontWeight: 700
    lineHeight: 32px
    letterSpacing: -0.4px
  headline-md:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 20px
    fontWeight: 600
    lineHeight: 26px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "Plus Jakarta Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: -0.15px
  title-md:
    fontFamily: "IBM Plex Sans"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 21px
    letterSpacing: 0px
  title-sm:
    fontFamily: "IBM Plex Sans"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  body-lg:
    fontFamily: "IBM Plex Sans"
    fontSize: 15px
    fontWeight: 400
    lineHeight: 22px
    letterSpacing: 0px
  body-md:
    fontFamily: "IBM Plex Sans"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "IBM Plex Sans"
    fontSize: 13px
    fontWeight: 400
    lineHeight: 18px
    letterSpacing: 0px
  label-lg:
    fontFamily: "IBM Plex Sans"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "IBM Plex Sans"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "IBM Plex Sans"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.3px
  mono-md:
    fontFamily: "IBM Plex Mono"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "IBM Plex Mono"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

HackMate uses a **4px base unit** with an **8px primary rhythm**.
- **Mobile (`390px`)**: Single-column fluid layout with `16px` horizontal page margins, `12px`–`16px` vertical section gaps, and a persistent 5-destination bottom navigation bar (`Home`, `Hackathons`, `Calendar`, `Tasks`, `More`).
- **Windows Desktop (`1280px+`)**: Three-region workstation shell—a fixed `240px` left navigation sidebar with team/hackathon switcher, a fluid main content workspace with `24px` padding and compact `36px`–`40px` interactive list rows, and a contextual `360px`–`400px` right-side inspector panel for task details, handoffs, and Git activity.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 16px
  desktop-margin: 24px
```

## Elevation & Depth

HackMate uses **Tonal Layers + Crisp 1px Hairline Borders** rather than drop shadows or blur effects.
- **No glassmorphism, no backdrop-blur, no glowing borders, no heavy shadows.**
- Depth is communicated by stepping surface tokens (`surface` → `surface-container-lowest` for primary cards in light mode, or `surface` → `surface-container-low` → `surface-container` in dark mode) paired with `1px` `outline-variant` borders.
- Interactive focus states use a crisp `2px` solid `primary` focus ring with `2px` offset.

## Shapes

A restrained, balanced-modern radius vocabulary—not every surface needs to be a card, and pills are reserved strictly for compact status indicators rather than oversized containers.

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 10px
  lg: 12px
  xl: 16px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp, mechanical, and understated. Interactive state changes (button presses, tab switches, checkbox toggles) resolve in `100ms`, while drawers and inspectors enter smoothly over `200ms`. Nothing loops or pulses decoratively. Honors `prefers-reduced-motion`.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 200ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Direct, technical, calm, and actionable—written for engineers under deadline pressure. Zero buzzwords ("Seamlessly", "Elevate", "Reimagine").
- **Capitalisation:** Sentence case for headings, labels, navigation, and buttons.
- **Terminology & State Distinctions:** Never conflate `in_progress` with `ready_for_review`, `ready_for_review` with `approved`, or `approved` with `done`. Never conflate a Git push with task approval, `prepared` with `submitted`, or a handoff notification with acknowledgement.
- **Action Labels:** Specific verb-noun phrases (`Submit for review`, `Approve & hand off`, `Acknowledge handoff`, `Link PR #12`).
- **Timestamps & Dates:** Explicit local timezone and tabular numerals (`Dec 20, 23:59 PST`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Tabs** → `@components/tabs.html` — `tabs-horizontal`, `tabs-with-icon`
