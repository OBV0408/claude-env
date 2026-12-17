# 05 — Design System

All values [V] from `components/App.scss` (tokens), component SCSS, and computed styles measured in Chromium at 1440×900. The palette matches **Radix Colors** (slate/indigo/grass/tomato/amber scales) [I — values coincide exactly, e.g. slate12 `#1C2024`, indigo11 `#3A5BC7`].

## Colour tokens
Applied via `.theme-light` / `.theme-dark` class; components only reference `var(--color-*)`.

| Token | Light | Dark |
|---|---|---|
| surface-base (page bg) | `rgb(252,252,253)` | `rgb(17,17,19)` |
| surface-subtle (nav bg) | `249,249,251` | `24,25,27` |
| surface-default (cards) | `255,255,255` | `33,34,37` |
| surface-hover | `240,240,243` | `39,42,45` |
| surface-pressed (selected list item) | `232,232,236` | `46,49,53` |
| surface-elevated | `224,225,230` | `46,49,53` |
| surface-positive / negative | `244,251,246` / `255,247,247` | `18,27,23` / `32,19,20` |
| surface-sorted (sorted column) | `247,249,255` | `20,23,38` |
| fig-default (primary text) | `28,32,36` | `237,238,240` |
| fig-subtle (secondary text) | `96,100,108` | `176,180,186` |
| fig-disabled | `205,206,214` | `67,72,78` |
| fig-accent (links/active) | `62,99,221` | `158,177,255` |
| fig-informational | `0,144,255` | `59,158,255` |
| fig-positive | `48,164,108` | `51,176,116` |
| fig-negative | `229,72,77` | `236,93,94` |
| fig-warning | `255,186,24` | `255,197,61` |
| primary-default (primary button) | `17,17,19` | `255,255,255` |
| primary-hover / pressed | `39,42,45` / `67,72,78` | `232,232,236` / `205,206,214` |
| default-button bg / border | `255,255,255` / `205,206,214` | `17,17,19` / `67,72,78` |
| ghost-button fig / hover / pressed | `62,99,221` / `237,242,254` / `210,222,255` | `158,177,255` / `24,36,73` / `37,57,116` |
| destructive bg / hover / pressed | `229,72,77` / `220,62,66` / `100,23,35` | `229,72,77` / `236,93,94` / `255,149,146` |
| border-default / subtle / focus | `205,206,214` / `224,225,230` / `17,17,19` | `67,72,78` / `46,49,53` / `255,255,255` |
| input bg / border / focus | `255` / `205,206,214` / `17,17,19` | `17,17,19` / `67,72,78` / `255` |
| segmented-control track / selected | `240,240,243` / `255,255,255` | `39,42,45` / `17,17,19` |
| tooltip-bg | `17,17,19` | `252,252,253` |
| chip bg / fig | `237,242,254` / `58,91,199` | `24,36,73` / `158,177,255` |
| badge bg / subtle / border / fig | `247,249,255` / `225,233,255` / `171,189,249` / `31,45,92` | `20,23,38` / `24,36,73` / `58,79,151` / `214,225,255` |
| banner surface / fig | `28,32,36` / white | `237,238,240` / `28,32,36` |
| stats-text-highlight | `1,51,105` | `103,133,165` |
| avatar-01..07 | `255,197,61` `247,107,21` `229,70,102` `142,78,198` `110,86,207` `0,144,255` `18,165,148` | same |
| logo-bg | `17,24,39` | white |

Icon recolouring: SVG `<img>` tinted via precomputed CSS filters, e.g. `--color-fig-default-filter: invert(10%) sepia(16%) saturate(506%) hue-rotate(169deg) brightness(92%) contrast(94%)` (generated with the codepen "sosuke" filter tool; "Loss" comments in source).

Hit-rate bar chart: bars use the **player's team colour** (`SUPPORTED_LEAGUES[league].teams.colors[theme][code]`), opacity 1 when the game beat the line and 0.5 otherwise (`react-web-utils.js` ~line 142) — e.g. Utah navy in screenshots.
Sportsbook brand tokens: `--color-sportsbook-{book}-{default|hover|pressed}` for ~25 books, e.g. draft-kings `97,181,16`, fan-duel `0,120,255`, bet-mgm `192,169,113`, caesars `10,50,49`, fanatics `230,63,47`, prize-picks `4,6,19`, bet-365 `2,123,91`. Team colours per league in `SUPPORTED_LEAGUES[league].teams.colors[theme][code]` (used for H2H bars, gradient headers; `headerGradientColor` per league, e.g. NBA `#00438C`, MLB `#051D42`).

## Typography
Font: **Inter** (rsms.me CDN); body fallback is Bootstrap's `-apple-system` stack. Utility classes `text-style-{size}-{variant}` where variant ∈ normal(400) | medium(500) | semibold(600) | bold(700) | tabular-* | underline-* | uppercase-* | italic.

| Class size | font-size / line-height | letter-spacing |
|---|---|---|
| h-1 | 30 / 36 | −0.64px |
| h-2 | 24 / 32 | −0.47px |
| h-3 | 20 / 28 | −0.33px |
| h-4 | 18 / 26 | −0.26px |
| body | 16 / 24 | −0.18px |
| label | 14 / 20 | −0.09px |
| caption | 12 / 16 | +0.01px |
Plus `text-style-title-01/02/52-x` display styles for social cheat-sheet images. Numbers use `tabular` variants (`font-variant-numeric: tabular-nums` [I]).
Observed usage: page titles ("Trends", "Hit Rates") h-3/h-2 semibold 20–24 px; list player names label-semibold 14 px; signals caption 12 px; odds label-medium.

## Spacing scale (frequency in SCSS)
gap: **8** (124×), 12 (88), 4 (79), 16 (78), 24 (39), 32 (15), 2, 20, 40, 48, 64. Padding favourites: 16, 12, 24, 8, `0 16px`, `4px 6px` (chips/badges), `8px 12px`, `20px 24px` (list cards, measured). ⇒ 4-px base grid.

## Radii
4 px (67×, buttons/inputs), 8 px (cards), 6 px (segmented control), 12 px (large cards — matchup cards, sidebar panels), 50% (avatars/logos), 16, 999/200 px (pills).

## Shadows
`--shadow-small: 0 1px 0 0 rgba(17,24,28,.10)` (buttons), `--shadow-large: 0 4px 6px 0 rgba(17,24,28,.09)` (popovers), `--shadow-small-dark`: 0.5 px hairline ring `#0C0C0E` for dark mode.

## Layout metrics (measured, 1440×900)
- Nav bar: height **48 px**, padding `0 32px`, bg surface-subtle, bottom border-default.
- Workstation pages: list column **376 px** (+1 px border), detail column 1062 px; list item padding `20px 24px`, ~144 px tall with 3 signals; selected item bg surface-pressed.
- Segmented control: 32 px tall, radius 6, padding 2.
- Home: content column 1014 px at x=25; sidebar 327 px at x=1088; matchup cards 3-up grid (~327×124, radius 12, subtle team-colour blur gradients `matchup-card-blur-home/away`).
- Container max-width 1440 px; Trends detail min 592 / max 1200.
- Body document height = viewport: columns scroll internally (`overflow:auto`), not the page.

## Iconography
Custom SVGs under `/assets/*.svg` (e.g. `assets/lock-open.svg`, `baseball-icon.svg`, signal icons: bolt = recent form, shield = head-to-head, pin = home/away, star = starter, ambulance/cross = injury, trophy = opponent rank). Team logos: `assets/team-logos/{sport}/{teamId}` (new, ID-keyed) and legacy `assets/logos/{league}/{code}`. Sportsbook logos: small square brand tiles. Font Awesome CDN referenced in bundle for a few legacy icons; Radix Icons in chat.

## Motion
Minimal: spinner, My-Picks drawer slide-in/out, betslip scan line + message fade, chat "pulse" (`opacity .35`), Swiper carousel transitions, `@react-spring/web` via nivo bar animations. `prefers-reduced-motion` respected in 2 places.
