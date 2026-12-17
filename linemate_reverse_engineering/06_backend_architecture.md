# 06 — Backend Architecture

## Hosts
| Host | What it is | Evidence |
|---|---|---|
| `linemate.io` (and `www.`) | Static SPA host **+ `/api/chat` endpoint**. Every path → `index.html` (SPA fallback). | [V] `server: Google Frontend`, `via: 1.1 google`, `x-cloud-trace-context`. ETag format `W/"724-1a2668d6ff8"` (= hex size-hex mtime) is the **Node `serve-static`/Express** signature [I-strong]; `GET /api/chat` → JSON 404, `OPTIONS /api/chat` → 204 with Express-style etag; chat client comment "A 401 is rejected before **OpenAI** runs" [V]. ⇒ Node/Express app on Google Cloud (App Engine or Cloud Run [U which]). |
| `api.linemate.io` | Main REST API | [V] Unmapped path returns Spring Boot default error `{"timestamp","status":404,"error":"Not Found","path"}`; Spring Security default headers (`X-Content-Type-Options`, `X-XSS-Protection: 1; mode=block`, `X-Frame-Options: DENY`, `Cache-Control: no-cache, no-store, max-age=0, must-revalidate`, `Pragma`, `Expires: 0`); CORS preflight = Spring `@CrossOrigin` defaults (`GET,HEAD,POST`, `max-age 1800`); app errors `{"code":404,"message":"Game NOPE cannot be found"}`, `{"code":401,"message":"Missing or invalid authentication token"}`. Served by Google Frontend, gzip. ⇒ **Java/Kotlin Spring Boot** on Google Cloud [I-strong]. |
| Firebase project `linemate-321320` | Authentication (Google, Apple, email/password), ID tokens verified by API | [V] firebase.js |
| `linemate.gdcgroup.io` | Affiliate click tracking for sportsbook offers | [V] config links |
| `linemate.onelink.me` | AppsFlyer OneLink deep links to app | [V] bundle |

## Request conventions [V]
- Base: `https://api.linemate.io/api/{scope}/v{n}/...` where scope is a league id (`nba`, `epl`…) or a domain (`users`, `payment`, `configuration`, `localization`, `betslip`, `imageAnalysis`, `status`).
- Headers from web: `Linemate-Client-Platform: web`, `Linemate-Client-Version`, `Linemate-Client-Build`, `Linemate-Client-Country`, `Linemate-Client-Locale`, `Authorization: Bearer <Firebase ID token>` (optional on public endpoints; required on users/payment).
- Note: the CORS preflight advertises only `authorization, linemate-client-platform` for the requested headers — Spring echoes requested headers; browsers send all custom headers in the same preflight [I].
- JSON, no envelope on success (raw arrays/objects). Versioned per resource (v1 trends/discovery, v3 games/teams/markets, v4 players).
- `cache-control: no-store` on everything → no CDN caching of API.
- Latency sample: `/nba/v3/games/current` 0.31 s, 293 KB raw / 12.7 KB gzip.

## Identity & access [V]
1. Firebase Auth on client → ID token.
2. API verifies token (Firebase Admin SDK [I]) and maps to a Linemate user (`/api/users/v1/current`, `uuid`).
3. `accessLevel`: `0` SUPERUSER, `1` FREE, `2` TRIAL, `3` PAID. Premium = 0|2|3.
4. Server-side gating observed: anonymous `GET /nba/v1/discovery/cards?premium=true` → `[]`; `/discovery/trends?premium=false` → `[]` [V]. Many premium restrictions are **client-side only** (tool pages redirect in JS; parlay tabs not fetched for free users) [V]; whether the server also restricts those endpoints for free tokens is [U] (not tested — would require probing gated data).

## Data model (inferred from responses) [V shapes / I storage]
Entities: **League → Season → Team, Player, Game**; **Market** (per game/team/player, `marketId = {league}:v1:{sha256}`) with **Books** (`{bookId: {over|under|cover|draw|yes|no: {current, opening, alternates{line: outcome}}}}`, each outcome `{value, odds{american,decimal,fractional}, operatorData{selectionId|outcomeId|eventId|marketId}}`); **Trend** (straight) = market + outcome + line + signals[], id = 64-hex hash; **Parlay trend** = legs[] + aggregated signals; **Prediction trend** = market selection + per-exchange trade metrics + price history.
IDs: game `YYYYMMDD-AWAY-HOME`; team/player UUIDs (Linemate's own) plus provider IDs `SRID` (`sr:player:…`), `SRGUID`, `optaId`, `statsPerformId`, `sleeperId`, `competitorId`.

Storage engine [U]. The volume (48 MB player-markets payload for one league-day, 1.58 MB teams payload with positional splits) suggests precomputed documents (e.g. Firestore/Mongo/Postgres JSONB + cache) recomputed by batch jobs [I].

## Pipelines (inferred)
```mermaid
flowchart TB
  subgraph Ingest
    SR[Sportradar: schedules, box scores, injuries, lineups, standings] --> N[Normalizer<br/>Linemate IDs]
    OP[Opta / StatsPerform: soccer] --> N
    OD[Odds feeds ~50 books & exchanges<br/>(operatorData ids per book)] --> M[Market builder<br/>main line + alternates]
    PM[Polymarket / Kalshi / Novig trades] --> X[Exchange metrics]
    W[Weather source] --> N
  end
  N --> ST[(Stats store: game logs,<br/>averages, rankings, splits)]
  M --> MK[(Markets store)]
  ST --> TG[Trend generator<br/>hit records per signal]
  MK --> TG
  TG --> TR[(Trends: straights, parlays,<br/>discovery groups, trending)]
  X --> PT[(Prediction trends)]
  TR & ST & MK & PT --> API[Spring Boot REST]
```
Evidence: signal hit records, rankings, matchupGrades, summaryTags, bettingSnapshot sentences are **delivered pre-computed** by the API [V]; the client only recomputes hit rates for the interactive workstation (line stepper, timeframe) from raw game logs [V].

## Refresh behaviour [V/I]
- Prediction trend `observedAt` was ~20 min older than the request time [V] → periodic batch (~15–30 min) [I].
- Odds carry `current` and `opening` (opening often null) [V]; frequency [U]. Client never polls: data refreshes only on navigation/reload [V]. No WebSockets/SSE except chat [V].
- `configuration.leagues[x].currentGamesCount`, `active`, `recordType` (REGULAR / PLAYOFF / PLAYOFF_CLAUSURA / PLAYOFF_APERTURA) control the league switcher and schedule queries.
- `trending` groups ("Most bet on", "Most searched", per-game) imply usage analytics feeding back into ranking [I].

## Payments [V source]
`GET /api/payment/v1/checkout?id={stripePriceId}&origin=&clientReferenceId={_fprom_tid}&promotionCodeId=` (Bearer) → `{redirect: <Stripe Checkout URL>}`; `GET /api/payment/v1/portal` → `{redirect: <Stripe Billing Portal URL>}`; return to `/success`. Stripe webhooks → accessLevel update [I]. Mobile IAP sets `purchasePlatform` (manage button disabled on web if not "web").

## Sports chat service [V source]
`POST /api/chat` on linemate.io with Firebase Bearer; body `{messages:[{role,content,image?}], league, preferences:{preferredProviders, localizedRegionProviders}, location}`; `Accept: text/event-stream` → SSE frames `data: {"type":"reset"|"text","delta"}|{"type":"done","result":{message,sources[],visuals[]}}|{"type":"error",...}`. Server is a Node BFF calling **OpenAI** with tool calls into Linemate data (visual types `trends`, `game_stats`, `betslip` reference Linemate trend cards) [I for tool-calling]. Debug payload includes cost data (`chat/debug-cost.js`).

## Third-party services (client) [V]
Firebase Auth · Stripe (via API) · Sentry (`@sentry/react`, functional consent) · Google Analytics 4 (gtag, analytics consent) · Amplitude (analytics-browser + autocapture, page-view, web-vitals, network-capture plugins; US/EU servers; session replay config hosts present) · Braze Web SDK (in-app messages, web push SW; marketing consent) · AppsFlyer PBA web SDK + OneLink smart script · Meta pixel (`connect.facebook.net`) · FirstPromoter (`cdn.firstpromoter.com`) · vanilla-cookieconsent · Polymarket / Kalshi embed widgets referenced (`embed.polymarket.com`, `widgets.kalshi.com`) · placehold.co images.
