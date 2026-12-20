---
name: "Undercover Tabletop"
description: "Crisp tabletop paper design system for an in-person Pass & Play Undercover party game in Flutter."
---

## Overview

Undercover Tabletop is designed for groups of friends gathered around a single phone in a bright room or cafe. It pairs a **Crisp Tabletop Paper** palette with **Editorial Neo-Flat** geometry: clean off-white paper surfaces, high-contrast ink typography, and crisp 1.5px borders that feel like physical secret-role dossier cards rather than a generic dark neon spy app.

The visual hierarchy keeps chrome quiet so the one focal moment on every screen—a player's secret word card, the active speaker's clue turn, or the voting ballot—reads instantly at arm's length.

## Colors

The palette uses a calm paper-neutral surface ramp (`#F7F9FB` to `#FFFFFF`) paired with a **Deep Teal** primary (`#005C55` / `#0F766E`) for primary actions and Civilian/safe states, and a **Rose Crimson** secondary (`#BA0035` / `#E21E49`) reserved strictly for Undercover reveals, elimination actions, and high-stakes voting moments. **Burnt Ochre** (`#7F4025`) serves as the neutral/Mr. White semantic accent.

- **Primary (`#005C55`):** Primary CTAs, active turn indicators, and Civilian role identity.
- **Secondary (`#BA0035`):** Elimination actions, suspicion/vote badges, and Undercover role identity.
- **Tertiary (`#7F4025`):** Mr. White neutral role identity and special-condition alerts.
- **Neutrals (`#F7F9FB` – `#191C1E`):** Crisp paper surfaces, stepped containers, and sharp ink text.

```yaml
colors:
  primary: "#005C55"
  on-primary: "#FFFFFF"
  primary-container: "#0F766E"
  on-primary-container: "#A3FAEF"
  secondary: "#BA0035"
  on-secondary: "#FFFFFF"
  secondary-container: "#E21E49"
  on-secondary-container: "#FFFBFF"
  tertiary: "#7F4025"
  on-tertiary: "#FFFFFF"
  tertiary-container: "#9C573A"
  on-tertiary-container: "#FFE5DB"
  error: "#BA1A1A"
  on-error: "#FFFFFF"
  error-container: "#FFDAD6"
  on-error-container: "#93000A"
  background: "#F7F9FB"
  on-background: "#191C1E"
  surface: "#F7F9FB"
  surface-container-lowest: "#FFFFFF"
  surface-container-low: "#F2F4F6"
  surface-container: "#ECEEF0"
  surface-container-high: "#E6E8EA"
  surface-container-highest: "#E0E3E5"
  on-surface: "#191C1E"
  surface-variant: "#D9E5E2"
  on-surface-variant: "#3E4947"
  outline: "#6E7977"
  outline-variant: "#BDC9C6"
  inverse-surface: "#2D3133"
  inverse-on-surface: "#EFF1F3"
```

## Typography

A three-family pairing balances geometric personality with legibility on 390px mobile screens: **Outfit** for display and section headings, **Hanken Grotesk** for UI copy and instructions, and **Geist Mono** for timers, player counts, and vote tallies with `tabular-nums`.

```yaml
typography:
  display-lg:
    fontFamily: "Outfit"
    fontSize: 40px
    fontWeight: 600
    lineHeight: 44px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "Outfit"
    fontSize: 32px
    fontWeight: 600
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-lg:
    fontFamily: "Outfit"
    fontSize: 28px
    fontWeight: 600
    lineHeight: 34px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Outfit"
    fontSize: 22px
    fontWeight: 600
    lineHeight: 28px
    letterSpacing: 0px
  title-md:
    fontFamily: "Outfit"
    fontSize: 18px
    fontWeight: 500
    lineHeight: 24px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Hanken Grotesk"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Hanken Grotesk"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Hanken Grotesk"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0px
  label-sm:
    fontFamily: "Hanken Grotesk"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
  mono-lg:
    fontFamily: "Geist Mono"
    fontSize: 24px
    fontWeight: 500
    lineHeight: 28px
    letterSpacing: 0px
  mono-sm:
    fontFamily: "Geist Mono"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile-first single-column layout built for a 390px viewport with generous 20px–24px page margins and a strict 4px spacing grid. Content is grouped by whitespace and stepped surface containers rather than heavy nested cards. Bottom primary action docks remain anchored with safe-area padding so one-handed Pass & Play handoffs feel effortless.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 12px
  gutter-lg: 16px
  gutter-xl: 24px
  section: 32px
  page-margin: 20px
```

## Elevation & Depth

**Editorial Neo-Flat**: depth is communicated through crisp 1.5px borders (`outline-variant` or `on-surface` at low opacity) and stepped tonal surfaces (`surface` -> `surface-container-lowest` -> `surface-container-low`) instead of blurred drop shadows or glowing effects. Active or selected cards step up to `surface-container-lowest` with a crisp `primary` or `secondary` border.

## Shapes

Controlled, tactile geometry inspired by physical tabletop cards: 12px corners for cards and secret-word dossiers, 8px corners for buttons and inputs, and pill radii reserved strictly for compact status badges and turn chips.

```yaml
rounded:
  sm: 4px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  full: 9999px
```

## Motion & Micro-interaction

Motion is crisp and tactile. Interactive taps and vote selections respond within 100ms, while secret card reveals and phase transitions decelerate smoothly in 220ms. No looping pulse animations, no decorative floating elements, and no layout-thrashing transitions.

```yaml
motion:
  state-change:
    duration: 100ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 220ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 150ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Playful, clear, and direct—like a concise board-game rulebook spoken by a friend.
- **Language:** Indonesian UI copy paired with established English party-game terms (`Civilian`, `Undercover`, `Mr. White`, `Pass & Play`, `Voting`).
- **Capitalisation:** Sentence case across all headings, buttons, and labels (never all-caps tracked eyebrows).
- **Action labels:** Verb-led outcomes (`Mulai Permainan`, `Lihat Kata Rahasia`, `Lanjut ke Voting`, `Eliminasi Pemain`).
- **Do's and Don'ts:**
  - **Do** use Material Symbols Outlined icons at uniform 18px–20px sizing.
  - **Do** use `tabular-nums` on all timers, player counts, and vote tallies.
  - **Don't** use emojis in UI labels, buttons, or badges.
  - **Don't** use hue gradients, gradient text, glowing effects, or glassmorphism blurs.

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Stepper** → `@components/stepper.html` — `stepper-standard`, `stepper-invalid`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
