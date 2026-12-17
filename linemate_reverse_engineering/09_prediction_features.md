# 09 — Prediction & Analytical Features

Linemate does **not** expose model-based projections for props. Its "predictions" are **descriptive historical hit rates** re-sliced by context ("signals"), ranked and paired with best available odds. Two quantities look model-like: `winPercentage` per team in games, and prediction-market `probability` (exchange prices).

## 1. Straight trends and signals [V]
A trend = (subject, market, outcome, line) + list of signals. Server computes each signal's `hitRecord {games, hits, pushes, misses, hitRate, average}` and a human sentence:

| Signal type | Description template (observed) | Annotation |
|---|---|---|
| RECENT_FORM | "Hit in 12 of last 14 games" | hit % |
| HEAD_TO_HEAD | "Hit in 2 of last 2 games vs CHI" | hit % |
| HOME_SPLIT / AWAY_SPLIT | "Hit in 5 of last 5 away games" | hit % |
| OPPONENT_RANK | "BOS is a good Rebounds matchup" (`positional`, `impact: positive`) | rank "27th" |
| INJURY_IMPACT | "Hit in 16 of last 16 games without Jordan Clarkson" (+`injuryReport`) | hit % |
| STARTER | "Hit in 24 of last 24 games as a starter" (`lineupStatus: Expected`) | hit % |
| WEATHER (NFL/MLB) | weather-conditioned record | |
| VERSUS_STARTING_PITCHER (MLB) | batter vs today's pitcher (`pitcher`) | |
| CTA | upsell placeholder signal | |

Observations [V]: sample window N varies per trend (14, 6, 10, 20 …) → server picks the window that makes the streak look strongest (e.g. "last 14" while 12/14 hit) [I: "longest qualifying streak" heuristic; exact rule U]. Hit % = `hits/games` (pushes counted as non-hits). Trends list shows top 3 summary signals.

**Ranking / selection** of trends server-side [U]: observed lists are sorted roughly by signal strength; filter params (`signals`, `markets`, `minimumOdds`, `outcome`, `lineType=main|alternate`, `gameIds`, `team`, `player`, `timeframe`, `splits`) narrow the set.

## 2. Client-side hit-rate engine (workstation) [V]
`buildTrendsData(league, type, games, betType, lineValue, marketId)` in `betting-utils.js`:
```
for each game log: v = statValue(game, market)   // e.g. points, or sum for combo markets
  total += v; home/away totals
  if v == line: push++
  else if (market is SPREAD ? v < line : v > line): hits++
hitPercentage  = round1(hits / n * 100)
missPercentage = round1((n - hits - push) / n * 100)
resultAverage  = round1(total / n)       (+ home/away averages)
```
Under-outcome hit = `hits==0 && push==0` per game. Parlay leg hit = every leg hit in that game. Used when the user changes **Line** (± stepper), **Timeframe** (Season, Matchup, Last 5/10/20/30), **Splits** (Home+Away/Home/Away), **With/Without teammate** (premium) — the UI re-fetches game logs (`/v4/players/{id}/games?timeframe=`) then recomputes. Chart: one bar per game, horizontal line at the prop line, bar highlighted if hit.

## 3. Props screener [V]
`/v3/markets/hitRates?timeframe=LAST_10&limit=50&outcomes=…` → rows sorted by hit rate (e.g. "100% 27/L27") with best price + book logo. Each row opens the player workstation.

## 4. Parlays [V]
- Types: **SGP** (SAME_GAME) and **Parlay** (CROSS_GAME). Built server-side from straight trends: legs with consistent narratives; aggregate signals e.g. "Each leg hit in at least 6 of last 7 games — 86%", "Each leg hit in at least 4 of last 5 games against their opponent — 80%", "Each leg hit in 4 of last 4 home/away games — 100%". Annotation = min leg hit-rate [I].
- Each parlay has a `featuredProvider`/`book` per leg and "Place it on {book} ↗" (operator deep link).
- Free users see previews (`/parlays/preview`, `freePreview` cards locked → `/pricing`); profile parlay tabs are only fetched for premium users.

## 5. Game-level analytics [V]
`winPercentage` (BOS 55.18 vs WAS 44.82 while BOS ML −485 ⇒ ~83% implied) — clearly **not** de-vigged odds; likely a Linemate model or historical-matchup metric [I]; formula [U]. `matchupGrades` A–F derived from team-for vs opponent-against rankings [I]. `summaryTags` (Form, Matchup Owner, Shooting, Rebounding) and `bettingSnapshot` sentences (ATS, O/U records, H2H average scoreline) are template text from stats.

## 6. Opponent Defensive Rank / Injury Impact / Starting Lineups / Starting Pitchers / Weather (premium) [V]
Each tool is a **view over straight trends filtered by one signal**: they page through `/v1/trends/straights?signals={OPPONENT_RANK|INJURY_IMPACT|STARTER|VERSUS_STARTING_PITCHER|WEATHER}&gameIds=…&markets=…` (limit 50 until exhausted) and group results by game/team/injured player; "View trends" links open `/trends?feed=<base64 JSON>` with `highlightedSignalType`, `without{id}`, `signalPitcherId`. Injury Impact also uses `/v3/teams/injuries`; Opponent Rank uses team `positionalStats`/rankings.

## 7. Prediction Market Hub [V]
`/v1/prediction/trends?limit=50&sortBy=` with 5 tools:
| Tool slug | Metric |
|---|---|
| most-volume | `volume` (USD) |
| largest-trades | `largestTrade` |
| biggest-movers | `priceMovement` (probability points) |
| markets-split | `marketSplit` (disagreement between exchanges [I]) |
| most-activity | `tradeCount` |
Detail: All-exchanges totals (Volume $2,363,258 · Largest Trade $251,535 · Activity 5,125 trades), per-exchange chips (Novig/Polymarket/Kalshi) with Volume, Movement "↑20 pts", Market Split, Largest Trade, Activity, and an SVG probability line chart (`priceMovementPoints`) with dashed reference line. List row shows probability % (e.g. "Moneyline 66%"). Available only if location country = US (or superuser).

## 8. Sports Chat (LLM) [V source]
Login-gated chat at `/{league}/tools/chat`. Sends full conversation + league + preferred books + location to `POST /api/chat`; streamed SSE text deltas, final `{message, sources[], visuals[]}`. Visuals validated client-side (≤4; types `trends` ≤6 cards with signals & prices, `game_stats` ≤50 points, one `betslip` ≤20 matches). Images can be attached (betslip screenshots). OpenAI backend per code comment; prompts/tools [U].

## 9. Betslip image import [V source]
Screenshot (drag/drop/paste) → base64 → `POST /api/betslip/v2/imageAnalysis` → `matches` legs → each resolved to a trend (`/v1/trends/straights/{id}`) → shown as "imported analysis" feed; "Add all to My Picks".

## 10. My Picks / price optimisation [V]
Legs keyed by `getBetslipLegKey` (dedupe) and `getBetslipCanonicalLegKey` (participant+market: adding Under replaces Over). `analyzeBetslipLegs` maps each leg onto each user book: finds the book's main line, or closest alternate line, its odds → per-operator slip; `POST /api/betslip/v2/details` returns combined parlay odds/links per operator; UI lets user pick the best book and "Place it on X". Best-odds rule: highest decimal odds among preferred books at that exact line (main or alternate). Main line rule: most common `current.value` across books (mode).

## Unknowns
Signal window selection rule, trend ranking score, `winPercentage` formula, matchupGrades thresholds, odds/prediction refresh cadence, chat prompt/tooling. See 14.
