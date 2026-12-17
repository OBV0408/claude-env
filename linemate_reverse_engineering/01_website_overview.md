# 01 — Website Overview

## What Linemate is [V]
"Sports analytics for everyone" (meta description). A sports-**betting research** product: it pre-computes historical **hit rates** of betting markets (player props, team bets) under several contexts ("signals": recent form, head-to-head, home/away split, opponent rank, injury impact, starter status, weather, vs starting pitcher), attaches live **odds from ~50 sportsbooks/exchanges**, and lets the user collect picks into a betslip ("My Picks") and click out to an operator with the legs pre-filled.

Surfaces: web SPA (linemate.io), iOS app (App Store id1635246793) and Android app (`com.linemate`) — the web shares a JS library `linemate-react-common` with the (React Native) mobile app [V: comments in network-utils.js mention React Native].

## Core features (all [V])
| Feature | Route | Free? |
|---|---|---|
| League home: today's matchups, trending parlays, trending props, prediction-market movers | `/{league}` | yes |
| Trends feed (Player / Team / Parlay / SGP) with filters + detail workstation | `/{league}/trends` | partially (parlay previews gated) |
| Props hit-rate screener + workstation (bet type, timeframe, splits, with/without teammate) | `/{league}/tools/props` | with/without locked |
| Stats leaderboard (team/player, total/per game) | `/{league}/tools/stats` | yes |
| Standings | `/{league}/tools/standings` | yes |
| Game summary (matchup, records, H2H, game markets) | `/{league}/summary/{gameId}` | yes |
| Player / team profile workstation | `/{league}/players/{id}`, `/{league}/teams/{code}/profile` | yes |
| Advanced tools: Opponent Defensive Rank, Starting Lineups, Injury Impact, Starting Pitchers, Weather Report | `/{league}/tools/...` | **premium only** (redirect) |
| Prediction Market Hub (Polymarket/Kalshi/Novig volume, trades, movement) | `/{league}/prediction-markets/{tool}` | US only |
| Sports Chat (LLM, streaming) | `/{league}/tools/chat` | login required |
| Betslip screenshot import (image → matched legs) | Trends/My Picks | yes |
| SEO pages | `/stats/{league}`, `/odds/{league}`, `/stats/{league}/players/{slug}--{id}` | yes |
| Pricing / Stripe checkout | `/pricing` | — |

## Business model [V]
- **Freemium subscription "Linemate+"**: Free $0; Monthly **US$14.99**; Annual **US$59.99/yr** (shown struck-through from US$149.99, "Save up to 60%"), free trial on annual. Stripe Checkout + Billing Portal via backend. In-app purchases on mobile (`purchasePlatform`).
- **Affiliate revenue**: per-US-state / per-country sportsbook offers in `/api/configuration/v3` (`affiliateOffers`, `advertising`, `affiliateOrder`), links through a tracking domain `linemate.gdcgroup.io` [V]; whether that is Gambling.com Group is [I].
- Referral tracking: FirstPromoter (`_fprom_tid` cookie passed as `clientReferenceId` to checkout) [V].
- Marketing claims on /pricing: "Trusted by 900k sports bettors", "1M+ betslips created" [V, unverified claims].

## Headline architecture
```mermaid
flowchart LR
  U[Browser SPA<br/>React 18 CRA] -->|static + /api/chat SSE| W[linemate.io<br/>Express on Google Cloud]
  U -->|REST JSON, Bearer Firebase ID token| A[api.linemate.io<br/>Spring Boot on Google Cloud]
  U -->|auth| F[Firebase Auth<br/>project linemate-321320]
  W -->|LLM| O[OpenAI]
  A --> D[(Stats + odds store)]
  A --> S[Stripe]
  P[Sportradar / Opta / StatsPerform] --> A
  B[Sportsbook & exchange odds feeds] --> A
  U -.consent-gated.-> T[GA4 · Amplitude · Braze · AppsFlyer · Sentry · FirstPromoter · Meta]
```
See 06/12 for evidence of each box.

## Scale indicators [V]
- 23 enabled league configs (`configuration.leagues`), 54 sportsbook configs in the client.
- `/api/nba/v3/markets?levelsToInclude=player` returned **48 MB** of JSON (all player markets × books × alt lines) — the backend holds a large live odds matrix.
- `/api/configuration/v3` = 543 KB (mostly affiliate offers per region).
