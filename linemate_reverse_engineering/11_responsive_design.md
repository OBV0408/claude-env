# 11 — Responsive Design

## Breakpoints [V — frequency of `@media` in SCSS]
| Query | Uses | Role |
|---|---|---|
| `max-width: 1023px` | 39 | **primary desktop→mobile switch** (3-column workstation collapses to single column) |
| `max-width: 1000px` | 20 | nav/home variants; also legacy JS threshold (`checkWidthAndRedirect`, width < 1000 → `/mobile`, now commented out) |
| `max-width: 500px` | 20 | small phones |
| `max-width: 768px` | 16 | tablets |
| `max-width: 1439px` | 16 | sub-1440 desktop tightening |
| `max-width: 1100px`, `1280px` | 9, 7 | sidebar narrowing |
| `min-width: 1200px`, `max 1919`, 900, 700, 672, 600, 550, 439/440, 375, 320 | 1–3 each | component-specific |
| `prefers-reduced-motion: reduce` | 2 | animation off |

Design container max-width 1440 px.

## Desktop (≥1024) [obs 1440×900]
- 48 px top nav with centered tabs and dropdowns.
- Trends/Props/Summary/Profile: list 376 px | detail flex | right picks sidebar ≈272 px inside detail.
- Home: 3-up matchup grid + carousels | 327 px sidebar.
- Columns scroll independently; document height equals viewport (measured `scrollHeight` 900).

## Mobile (<1024) [obs 390×844]
- Nav: wordmark left; right icons **search, My Picks (betslip icon), theme toggle (sun), hamburger**. Login/trial and league selection move into the hamburger menu (accordion groups Tools, Prediction Market Hub, Profile).
- Trends: single column list with same card design (full width, 20/24 px padding); selecting a card switches to a detail view (`profileMobileView: 'detail'` state) rather than side-by-side.
- Workstation header segmented controls have `-desktop` and `-mobile` variants; game-log tables have a dedicated mobile table (`trends-page-game-log-table-mobile`).
- Home `/nba` on mobile: see `screenshots/mobile_nba.png`; separate `-desktop`/`-mobile` title/date classes exist (`home-page-title-text-mobile`) and carousel controls have `desktop-only`/`mobile-only` variants [V]; exact stacking of sidebar content [I].
- Pricing: plan cards stack; testimonials in Swiper carousel.
- `/mobile` is a marketing landing ("Go from research to bet in seconds…", 18+ leagues) used for app acquisition; not auto-redirected anymore.
- Cookie notice is a bottom sheet card (obs).

## Differences summary
| Aspect | Desktop | Mobile |
|---|---|---|
| Navigation | tabs + hover dropdowns | icon bar + hamburger drawer |
| Workstation | 3 columns | list → detail stack |
| My Picks | sidebar panel + drawer | drawer from nav icon |
| Tables | full columns | condensed mobile tables, horizontal scroll |
| Theme toggle | inside avatar menu | top-level sun icon |

Screenshots: `screenshots/mobile_*.png` vs `screenshots/desktop_*.png`.
