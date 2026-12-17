# 15 — Complete Technical Blueprint (functionally equivalent platform)

Goal: a sports-betting research platform with Linemate's capabilities. Linemate's own choices are noted; recommendations are marked **Rec**. Build original branding/UI — reproduce behaviour, not Linemate's name, logos or copy.

## 1. System overview
```mermaid
flowchart LR
  subgraph Clients
    Web[Web SPA]:::c
    App[Mobile app]:::c
  end
  Web & App -->|REST/JSON + Firebase/OIDC JWT| GW[API service]
  Web -->|SSE| Chat[Chat BFF]
  Chat --> LLM[(LLM provider)]
  Chat --> GW
  GW --> PG[(Postgres)]
  GW --> RC[(Redis cache)]
  Jobs[Ingest + compute workers] --> PG
  Jobs --> RC
  Feeds[Stats provider · Odds aggregator · Exchanges · Weather] --> Jobs
  GW --> Pay[Stripe]
  Pay -->|webhooks| GW
  classDef c fill:#eef;
```
Linemate: Spring Boot API, Express static+chat, Firebase Auth, Google Cloud. **Rec** for a new build: any typed backend (Spring/Kotlin, Go or Node/TS), Postgres (JSONB for markets/books), Redis for hot reads, a job runner (Cloud Scheduler + Cloud Run jobs, or Temporal).

## 2. Data model (minimum)
```sql
league(id text pk, sport, schedule_format, current_season int, record_type, enabled bool, active bool, config jsonb)
team(id uuid pk, league_id, code, name, city, provider_ids jsonb, colors jsonb)
player(id uuid pk, league_id, team_id, first_name, last_name, position, number, bio jsonb, provider_ids jsonb)
game(id text pk /*YYYYMMDD-AWAY-HOME*/, league_id, season, type, starts_at timestamptz, status, home_team_id, away_team_id, venue jsonb, provider_ids jsonb)
player_game_stat(player_id, game_id, team_id, opponent_id, is_home bool, started bool, stats jsonb /*points, points1q…*/, primary key(player_id, game_id))
team_game_stat(team_id, game_id, is_home, stats_for jsonb, stats_against jsonb, score, opp_score)
injury(player_id, team_id, status, detail, updated_at)
lineup(game_id, team_id, confirmed bool, players jsonb)
market(id text pk /*league:v1:hash*/, league_id, game_id, level /*player|team|game*/, name, type, subject_id, updated_at)
market_price(market_id, book_id, outcome /*over|under|cover|draw|yes|no*/, line numeric, is_main bool, odds_decimal numeric, odds_american int, operator_data jsonb, observed_at, opening bool)
trend(id char(64) pk, league_id, game_id, type, subject_id, market_id, outcome, line, alternate bool, score numeric, signals jsonb, generated_at)
parlay(id char(64) pk, league_id, parlay_type, game_ids text[], legs jsonb, signals jsonb, score numeric, generated_at)
prediction_selection(id text pk, league_id, market_id, outcome, line, aggregate jsonb, per_exchange jsonb, observed_at)
app_user(uuid pk, auth_uid unique, email, username unique, first_name, last_name, access_level smallint /*0 super,1 free,2 trial,3 paid*/, purchase_platform, preferences jsonb)
subscription(user_uuid, provider /*stripe|apple|google*/, status, plan, period_end, external_id)
config_doc(key pk, value jsonb, updated_at)  -- localized features, affiliate offers, leaderboard filter groups
```

## 3. Pipelines (workers)
1. **Schedule/roster/injury sync** (every 15 min; lineups every 5 min pre-game).
2. **Box-score ingest** after games (+ live if desired) → `player_game_stat`, `team_game_stat`; recompute season/average/cumulative stats, positional-against stats, rankings (1 = best) per stat.
3. **Odds sync** (every 1–5 min for active games): normalize books → markets/outcomes/alternates; keep `operator_data` per book for deep links; compute main line = mode across books.
4. **Trend generation** (after odds sync, debounced): for each (subject, market, outcome, main/alt line) compute signals:
   - RECENT_FORM: choose window N∈[5..20] maximizing a confidence score (e.g. Wilson lower bound of hit rate) — **Rec**; Linemate's exact rule is unknown.
   - HEAD_TO_HEAD (vs opponent, last 2 seasons), HOME_SPLIT/AWAY_SPLIT (matching today's venue), OPPONENT_RANK (opponent's positional rank allowed for the stat; "good matchup" if bottom third), INJURY_IMPACT (games where teammate X absent and X is OUT today), STARTER (games started, lineup status), WEATHER, VERSUS_STARTING_PITCHER.
   - hit rule: over → v > line; under → v < line; spread cover → margin-adjusted; equal → push.
   - Keep trend if ≥1 summary signal passes threshold (e.g. hitRate ≥ 75% with n ≥ 4); score = weighted signals × odds value; store top signals with description templates (i18n keys + params).
5. **Parlay builder**: combine top trends (same game for SGP, different games for cross); aggregate signals "Each leg hit in at least k of last n" (min over legs); avoid conflicting/correlated legs (same player+market).
6. **Trending**: aggregate user events (adds to picks, searches, click-outs) per day → "Most bet on", "Most searched", per-game groups.
7. **Prediction markets**: ingest exchange trades (Polymarket/Kalshi/Novig APIs), map to markets, compute volume, trade count, largest trade, last probability, movement over 24–48 h, cross-exchange split, price points series. Every 10–20 min.

## 4. API surface (mirror of 07, versioned)
- `GET /api/configuration?platform=` (cache 1 h client side), `GET /api/localization/current` (IP geo).
- `GET /api/{L}/games/{current|upcoming}?format=`, `/games/{id}`, `/games/{id}/markets?levels=`.
- `GET /api/{L}/teams`, `/teams/{code}`, `/teams/{code}/{games|roster|injuries|markets|trends/...}`, `/teams/rankings?timeframe&type&stat&order`.
- `GET /api/{L}/players/{id}`, `/players/{id}/{games|markets|trends/...}`, `/players/search`, `/players/rankings`.
- `GET /api/{L}/trends/straights?offset&limit&preferredProviders&type&markets&outcome&minimumOdds&gameIds&signals&lineType&team&player`, `/trends/straights/{id}`, `/trends/straights/trending`, `/trends/parlays?parlayType`, `/trends/parlays/preview`.
- `GET /api/{L}/markets/hitRates?timeframe&limit&outcomes&oddsFormat`.
- `GET /api/{L}/prediction/trends?sortBy&limit`.
- `POST /api/betslip/details`, `POST /api/betslip/operatorLinks`, `POST /api/betslip/imageAnalysis`.
- `GET/POST /api/users/current|setup|update|delete|checkUsernameAvailability`.
- `GET /api/payment/checkout?priceId&promotionCodeId&clientReferenceId` → `{redirect}`; `GET /api/payment/portal`; `POST /api/payment/stripe-webhook`.
- `POST /api/chat` (SSE: `reset`, `text{delta}`, `done{result}`, `error`).
- **Rec**: enforce premium server-side (return truncated signals / locked flags for free users) — Linemate relies partly on client gating.
- Error envelope `{code, message}`; `Cache-Control: no-store` for user data, but **Rec** short public caching (30–60 s) on league feeds to cut load.

## 5. Front-end
- React SPA (Linemate: CRA + React 18 + Router v5 + Context). **Rec**: Vite or Next.js (SSR/SSG for `/stats`/`/odds` SEO pages, which Linemate renders client-side only), React Router v6, TanStack Query for caching/pagination, TypeScript.
- Global context: league, user/attributes, configuration, location, preferredProviders, betslip, enabledFeatures, theme.
- Fetch wrapper adding client platform/version/country/locale headers + bearer token.
- IndexedDB persistence for config/location/betslip (1 h TTL).
- Layout: 48 px nav; 3-column workstation (376 px list | flex detail | ~272–327 px picks sidebar); collapse <1024 px to list→detail.
- Design tokens: copy the *structure* from 05 (surface/fig/border/primary tokens, light+dark, 4 px grid, Inter type scale 30/24/20/18/16/14/12) with your own palette.
- Components: NavBar (league select, tools menus, search), ListColumn (tabs, filters dialog, infinite scroll), TrendCard, SignalRow, HitRateBoxes, HitRateChart (bar + line), StatsTable, PicksSidebar (add legs, line stepper, price comparison), BetslipDrawer, MatchupCard, ParlayCard, PredictionChart, Pricing cards, Consent banner.
- Hit-rate engine in a shared lib (see 09 §2) for instant recompute when the user changes line/timeframe/splits.

## 6. Cross-cutting
- **Auth**: Firebase/any OIDC; Google + Apple + email; server maps `auth_uid` → user.
- **Payments**: Stripe Checkout (trial on annual), Billing Portal, webhooks update `access_level`; App Store / Play server notifications for mobile.
- **Geo & compliance**: country/region features, books allowed per state, prediction markets US-only, 18+/21+ messaging, responsible gambling page, consent manager with GPC + state-specific opt-in (CO, MD strict; non-US strict).
- **Affiliate**: offer catalogue per region, ordered tiers, click-out tracking, impressions.
- **Analytics**: product events (screen_viewed, tool_opened, trend_added_to_my_picks, checkout_tapped, operator_click_out, …) behind consent.
- **Observability**: Sentry, request timing via fetch wrapper.
- **Security**: do **not** ship source maps publicly; keep premium data server-gated; rate-limit search/chat/image endpoints.

## 7. Delivery plan
| Phase | Scope |
|---|---|
| 1 MVP (1 league, NBA) | schedule/stats/odds ingest, trend generation (Recent form, H2H, Home/Away), Trends page, player workstation, price comparison, auth |
| 2 | Home page, props screener, game summary, standings, leaderboard, My Picks + deep links (2–3 books) |
| 3 | Parlays (SGP/cross), premium tiers + Stripe, advanced signals (opponent rank, injury impact, starters) and tool pages |
| 4 | More leagues (NFL, MLB, NHL, soccer via config-driven league definitions), i18n, geo features, affiliate system |
| 5 | Prediction markets hub, betslip image import, LLM chat, mobile app sharing the common lib |

## 8. Key algorithms (reference)
```js
// main line = most frequent current line across (preferred) books
mainLine = mode(books.map(b => b[firstOutcome].current.value))
// best price at a line: highest decimal odds, main or alternate
best = argmax(books, b => (b[o].current.value===line ? b[o].current : b[o].alternates[line])?.odds.decimal)
// hit record
hits = games.filter(g => outcome==='under' ? v(g) < line : spread ? v(g) < line : v(g) > line).length
push = games.filter(g => v(g) === line).length
hitRate = hits / games.length * 100
// parlay aggregate signal
"Each leg hit in at least {min(hits_i)} of last {n}" ; annotation = min(hitRate_i)
// betslip canonical key: league|subject|market  (replace opposite outcome)
```
