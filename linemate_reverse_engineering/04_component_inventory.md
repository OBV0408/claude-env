# 04 — Component Inventory

All names/paths are from the recovered source [V]; line counts in parentheses. Styling: one `.scss` per component, BEM-ish kebab classes prefixed with the component name (e.g. `navigation-bar-tab-selected`, `trends-page-list-items-item`).

## Shell / layout
| Component | Role |
|---|---|
| `App.jsx` (1322) | Boot, global context, router (03) |
| `NavigationBar.jsx` (959) | Fixed 48 px top bar (`.navigation-bar`, bg `--color-surface-subtle`, padding `0 32px`) + `.navigation-bar-placeholder` spacer. Left: wordmark, league dropdown trigger. Middle: Home, Trends, Tools ▾ (hover panel), Prediction Market Hub ▾. Right: player/team **search** (dropdown with Player and Team sections, "no result" state; uses `/v3/players/search?searchTerm=` and `/v3/teams/search`), Log in, Start free trial, or Avatar menu. Mobile: hamburger → full menu with expandable Tools / Prediction Market / Profile groups, theme picker. Also hosts My Picks slide-in modal (`@keyframes navigation-bar-picks-modal-slide-in/out`). |
| `Footer.jsx` | Socials + legal links; `pageFooter` variant |
| `GlobalContext.jsx` | `React.createContext` |
| `PrivacyNotice.jsx` / `PrivacyPreferencesLink.jsx` | Regional consent notice (vanilla-cookieconsent) |
| `ToastModal.jsx` | "What's new" modal (feature version gate) |
| `HomeSidebar.jsx` + `HomeSidebar/*` | Right column (≈327 px): My Picks, Download-app promo, Linemate+ promo, Trending (Most bet on / Most searched segmented), Trending leagues, Prediction markets (Most Volume), Newsletter, Promo card |
| `ListComponent.jsx` (697) | Generic left list column: title, filters button (opens filter dialog of `InputSelection`s), segmented tabs, scroll list, loader sentinel |

## Trend / workstation family
| Component | Role |
|---|---|
| `TrendContent.jsx` (330) | Trend list card: team logo, player short name, `@`/`vs` opponent, market text, best odds + book logo, up to 3 signal rows (icon + description + %) |
| `TrendDetails.jsx` (461) | Detail header + signal summary boxes ("Recent Form 86% 12/L14") |
| `TrendsWorkstation.jsx` (1454) | Center workstation: bet type/timeframe/splits/with/without filters, hit-rate bar chart, stats table, game log |
| `GamelogDetails.jsx` (1135), `GameLogDetailsTrends.jsx` (1093) | Game log tables (per-game rows, hit/miss colouring), parlay leg records |
| `HitRateChart.jsx` + `HitRateChartInfo.jsx` | `@nivo/bar` ResponsiveBar, line overlay at the prop line, bar colour = team colour, opacity 1 for hit / 0.5 for miss, theme `RESPONSIVE_BAR_THEME` |
| `HitRateEntry.jsx` | "Over 90% 9/10" summary block |
| `SupportingStats.jsx` | Stats table "Recent Form / Season" GP, PTS, AST, REB, MIN |
| `ProfileWorkstation.jsx`, `StatsProfile.jsx` | Player profile wrappers |
| `WorkstationInjuries.jsx` | Team injury list |
| `PicksSidebar.jsx` (638) | Right panel: My Picks count, "Add to My Picks" leg buttons (odds + book logo), Line stepper (− / +), Price Comparison list (book rows, click-out ↗), Linemate+ mini-ad |
| `PriceComparison.jsx` | Over/Under segmented + list of books sorted by odds |
| `MyPicks.jsx`, `MyPicksWithOffers.jsx` | Betslip view grouped by league/game; per-operator "Place it on X" deep link |
| `BetslipImportZone.jsx` (532) + `BetslipScanningLoader.jsx` | Drag/drop or paste screenshot → base64 → `/api/betslip/v2/imageAnalysis`; scanning animation (`betslip-scan-line`, `betslip-message-fade`) |
| `QuickPicksSection/Line/Leg.jsx` | Compact pick rows |
| `NewMatchupCard.jsx`, `Last5GamesCard.jsx`, `NewHorizontalComparisonBar.jsx` | Game summary pieces (H2H bars coloured with team colours) |
| `PredictionMarketEntry.jsx`, `PredictionMarketGraph.jsx` (420) | Exchange row; custom SVG probability line chart with dashed reference line and gradient fill |
| `SportsChatAnswer/Visuals/Debug.jsx` | Chat message rendering, trend-card visuals, cost/debug panel |

## Home page sections (`components/HomePage/`)
`TrendingTodaySection`, `TrendCard`, `ParlaysSection` (Trending Parlays of the day, `hpc-card` with 3 legs + 3 aggregate signals + "Place it on {book}"), `TeamAndPlayerProps`, `HundredPerCentClubSection` (100% hit-rate plays), `AdvancedToolsSection` (tool promo carousel), `HomeOffersSection`, `HomeAffiliateBanner`, `HomeCheckoutCard`. Carousels use `CardCarousel.jsx` (Swiper with navigation/pagination modules).

## Primitives
| Component | Notes |
|---|---|
| `Button.jsx` | props `type: primary|secondary|invisible|destructive`, `enabled`, `text`, `typography`, `icon`, `iconLeft`, `href`, `onClick`; `.button-container` radius 4 px, `box-shadow: var(--shadow-small)`, gap 8 px, icons 24 px; disabled = `-disabled` suffix class. Nav "Start free trial" = secondary 28 px tall. |
| `SegmentedControl.jsx` / `TabToggle.jsx` | Track `--color-segmented-control-default`, 32 px tall, radius 6 px, padding 2 px; selected pill `--color-segmented-control-pressed` |
| `Chip.jsx` | `--color-chip-bg` / `--color-chip-fig`, pill |
| `InputSelection.jsx` | Radix **Select** (single) or Radix **Checkbox** list (multi) with label; lock icon variant for premium filters |
| `Dialog.jsx`, `BasicDialog.jsx` | Radix **Dialog** |
| `Avatar.jsx` | Radix **DropdownMenu**; initials avatar coloured from `--color-avatar-01..07` |
| `RadioGroup.jsx`, `Checkbox.jsx`, `ToggleSwitch.jsx` | Radix RadioGroup / custom |
| `Table.jsx`, `BorderlessTable.jsx` | Stats tables |
| `SearchField.jsx`, `PaginationButtons.jsx`, `DetailPageTabs.jsx` | |
| `EmptyState.jsx` | Icon + title + subtitle + optional CTA |
| `Loader.jsx` | CSS spinner (`@keyframes spin`) |
| `InformationalBanner.jsx` | Inline info/warning banner |
| `OfferCard`, `SmallOfferCard`, `BonusCard`, `HomeAffiliateOfferCard`, `OfferPopup` | Affiliate offers (logo, headline, T&Cs, CTA) |
| `PricingPopup.jsx` | Upsell modal |
| `initials-image.js` | Player avatar fallback (no player photos: `imageURL` null in API) |

## Pages (`pages/`)
Home, Trends (1096), Props, Leaderboard (1225), Standings, GameSummary (1433), Cheatsheet + cheatsheetConfig (social image layouts), PredictionMarkets, SportsChat, OpponentDefensiveRank, InjuryImpact, StartingLineups, StartingPitchers, WeatherReport, Pricing (826), Profile (988), Login, Signup, ForgotPassword, PasswordResetAction, ManageSubscription, Bonuses (parked), Download, DownloadW2A, MobileLandingPage, Privacy, Terms, Support, GenerateTrend, Socials (2409, internal), 404, seo/StatsPage.

## Composition pattern (desktop)
```
NavigationBar (48px fixed)
└─ Page container (max-width 1440)
   ├─ ListComponent column (376px)  — feed of TrendContent cards, tabs, filters
   ├─ Detail column (flex)         — TrendDetails / TrendsWorkstation / GameSummary
   └─ PicksSidebar (≈272–327px)    — My Picks, Price Comparison, upsell
```
Home uses a content column (≈1014 px) + HomeSidebar (327 px).
