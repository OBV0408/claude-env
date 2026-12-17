# 10 — User Workflows

All flows are reconstructed from source [V] and, where marked (obs), observed in the rendered app.

## W1. First visit → league home (obs)
```mermaid
flowchart TD
  A[GET linemate.io/any] --> B[index.html + main.js]
  B --> C{IndexedDB config fresh?}
  C -- no --> D[GET /configuration/v3]
  C -- yes --> E
  D --> E[GET /localization getCurrentLocation]
  E --> F[Consent policy by country/region<br/>NOTICE (most US states) or STRICT_OPT_IN]
  F --> G[Render route; '/' -> /{defaultLeague}]
  G --> H[Home: games/current, upcoming, teams,<br/>trends/straights limit 4/5, trending,<br/>parlays/preview SGP+CROSS, prediction/trends limit 3,<br/>discovery/preview]
```

## W2. Research a trend → add to My Picks → bet (obs up to click-out)
```mermaid
flowchart TD
  T[/nba/trends] --> L[List: GET /v1/trends/straights?offset=0&limit=20&preferredProviders]
  L --> S[Auto-select first card -> detail]
  S --> D1[GET /v4/players/{id}, /games?timeframe=RANGE_2024_2026]
  D1 --> UI[Hit-rate boxes + bar chart + stats table + price comparison]
  UI -->|scroll| L2[GET next page offset+=20 until page<20]
  UI -->|Add to My Picks| P[addLegsToBetslip -> canonical dedupe -> IndexedDB]
  P --> P2[analyzeBetslipLegs per book -> POST /betslip/v2/details]
  P2 --> P3[My Picks drawer: per-book combined odds]
  P3 -->|Place it on Book ↗| O[POST /betslip/v1/operatorLinks -> open web/ios/android deep link]
  UI -->|Price row ↗| O
```
Free user clicking a locked parlay preview → `/pricing`.

## W3. Filter trends
Filter button → Dialog of `InputSelection`s (Bet Type multi, O/U, Min Odds, Game, Signals/Trends, Line Type main/alt, Team, Player, Parlay legs) → state `listFilters[tab]` → `filtersToQueryParamsDict` → refetch offset 0. Advanced filters locked (lock icon) for non-premium [V].

## W4. Props workstation (obs)
`/tools/props` → `GET /v3/markets/hitRates?limit=50` list → select row → `GET /v4/players/{id}`, `/games?timeframe=LAST_10`, `/markets`, team `/roster`, `/injuries` → change Bet Type / Timeframe / Splits → refetch games → client `buildTrendsData` → chart & Over/Under %; Line stepper ± recomputes locally; With/Without locked for free.

## W5. Game summary (obs)
Click matchup card → `/nba/summary/{gameId}` → `GET /v3/games/{id}`, `/games/{id}/markets?levelsToInclude=game,team`, both teams `/v3/teams/{code}`, `/games?sortingOrder=DESC` (season), `&timeframe=LAST_5`, `&timeframe=MATCHUP&opponent=` + left list of game trends → Records segmented (Season / Last 5 / Head to Head), H2H comparison bars with "Filter by game" date select, Add-to-picks for ML/Spread/Total.

## W6. Sign up → trial checkout
```mermaid
flowchart TD
  A[Start free trial] --> B[/signup?origin=/pricing]
  B --> C{Method}
  C -- Google/Apple popup --> D[Firebase signInWithPopup]
  C -- Email --> E[checkUsernameAvailability -> createUserWithEmailAndPassword]
  D -- isNewUser --> F[POST /users/v1/setup {firstName,lastName,username}]
  E --> F
  F --> G[redirect to origin /pricing]
  G --> H[Plan CTA -> GET /payment/v1/checkout?id=priceId&clientReferenceId=_fprom_tid]
  H --> I[Stripe Checkout (redirect)] --> J[/success] --> K[accessLevel 2/3 on next /users/v1/current]
```
If `?checkout=` is present at signup (newsletter flow), checkout starts right after account creation.

## W7. Manage subscription
Profile or Pricing "Manage" (accessLevel 3 and `purchasePlatform` web) → `GET /payment/v1/portal` → new tab Stripe Billing Portal. App-store purchases: link to App Store / Play subscriptions.

## W8. Login / password reset / verify email
Login (Google, Apple, email+password, `?origin=` return) · Forgot password → Firebase `sendPasswordResetEmail` → `/authentication/action?mode=resetPassword&oobCode=` → `confirmPasswordReset` · Verify email via `/verify-email?email=&code=` → `PUT /users/verifyEmail`.

## W9. Premium tool (e.g. Injury Impact)
Nav Tools ▾ → (free: link `#`, lock) / (premium) `/nba/tools/injury-impact` → `GET /v3/teams/injuries` + paged `/v1/trends/straights?signals=INJURY_IMPACT&limit=50` → grouped by injured player → "View trends" → `/nba/trends?feed=<base64 {without:{id}, highlightedSignalType}>`. Free → JS redirect to `/{league}` (obs).

## W10. Prediction markets (obs)
Nav Prediction Market Hub ▾ → `/nba/prediction-markets/most-volume` → `GET /v1/prediction/trends?limit=50&sortBy=volume` → select row → exchange chips switch chart/metrics → "Checkout" adds selection to My Picks (exchange as book).

## W11. Sports chat
`/nba/tools/chat` (redirect `/login` if anonymous, obs) → type question (optionally image) → streaming answer with trend cards/game charts/betslip visuals → add cards to My Picks.

## W12. Consent
Location → policy → vanilla-cookieconsent banner ("We value your privacy… Close", obs on mobile) → categories functional (Sentry), analytics (GA4, Amplitude), marketing (Braze, AppsFlyer, Meta, FirstPromoter). GPC signal forces necessary-only. Withdrawal → page reload to unload SDKs. `/privacy?preferences=1` opens preferences.

## Error / empty conditions (all)
- API failure → `jsonOrDefault` returns `[]`/`{}` → EmptyState or empty list (no error toast).
- Unknown game → 404 JSON → summary shows empty sections.
- Disabled league → redirect to default league.
- Not premium on gated route → redirect; not US on prediction markets → redirect to `/{league}`.
- Not logged in on chat → `/login`.
