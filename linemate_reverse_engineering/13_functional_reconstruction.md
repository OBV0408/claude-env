# 13 — Functional Reconstruction

Format per feature: **Action → Interface response → Data → Backend → Result → Errors → Dependencies → Minimum architecture.** Evidence as in earlier files (V unless marked).

## F1. League home
- Action: open `/{league}`.
- UI: "Today's Matchups {date}" grid (team logos, codes, time), "Show more"; Trending Parlays of the day carousel (3-leg cards w/ aggregate signals + "Place it on {book}"); Team & player props; 100% club; Advanced tools promo; offers; sidebar (My Picks, app download, Linemate+, Trending Most bet on/Most searched, Trending leagues with game counts, Prediction markets Most Volume).
- Data/API: games current/upcoming, teams, `trends/straights?limit=4|5`, `trends/straights/trending`, `parlays/preview` (SGP + CROSS with league-specific `markets=`), `prediction/trends?limit=3&sortBy=volume`, `discovery/preview/straights`; config `leagues[].currentGamesCount`.
- Errors: empty sections hidden/empty.
- Min arch: schedule service, trend service with "trending" aggregation, parlay generator, prediction metrics, config service.

## F2. Trends feed + detail
- Action: `/trends`, pick tab Player/Team/Parlay/SGP, scroll, filter, select.
- UI: list cards (subject, opponent, market+line, best odds + book logo, 3 signals with %); detail header "J. Jackson: Over 5.5 REB+AST @ CHI" with team gradient; Hit Rates boxes per signal (click switches chart context); bar chart vs line; Stats table (Per Game/Total: Recent Form vs Season); sidebar Add to My Picks, Price Comparison (books sorted by odds, ↗ for click-out books), Linemate+ ad; locked "Unlock the full trend analysis" section for free users.
- API: `GET /v1/trends/straights` & `/parlays` (offset/limit 20 + filters + preferredProviders); detail `GET /v4/players/{id}`, `/games?timeframe=RANGE_{y-2}_{y}`; direct link `?selectedId` → `GET /v1/trends/straights/{id}`.
- Custom feeds: `?feed=base64(JSON {endpoint?, queryParams?, cards?, without?, highlightedSignalType?, importedTrendsKey?})` reused by tools, chat and imports.
- Gating: free-preview cards → `/pricing`; `without` feeds stripped for free users.
- Min arch: trends table with signals JSON; filterable paginated endpoint; player game-log endpoint.

## F3. Props screener & workstation
- UI: list sorted by hit rate ("100% 27/L27", odds, book); workstation filters Bet Type, Timeframe (Season, Matchup, Last 5/10/20/30), Splits (Home+Away/Home/Away), With/Without (premium lock); Over %, Under %, Average per game; chart; Season Stats table; Line stepper; Over/Under add buttons with best price; Price Comparison Over/Under.
- API: `/v3/markets/hitRates`, `/v4/players/{id}`, `/games?timeframe=`, `/markets`, team roster & injuries.
- Logic: client `buildTrendsData` (see 09 §2). Best price via `getBookEntryBasedOnBestOdds` (max decimal at line, main or alternate). Main line = mode of books' `current.value`.

## F4. Stats leaderboard
- UI: Team Stats / Player Stats tabs; Total / Per Game toggle; Type (Offensive/Defensive), Timeframe ("26-27 Season"…), Split; sortable columns (sorted column tinted `surface-sorted`, arrow); team logos; Legend link.
- API: `GET /api/{L}/v3/teams/rankings?timeframe=SEASON_2026&type=offensive&stat=cumulativeStats.offensive.points&order=DESC` (players: `/v4/players/rankings`). Columns per league from `LEADERBOARD_*_COLUMNS_BY_LEAGUE`; filters from `configuration.leaderboard[L].filterGroups`.
- AbortController cancels stale requests on rapid changes.

## F5. Standings
`GET /v3/teams/rankings` (no params) → `buildStandings` groups by division/conference/league/group (whichever present; else overall), sorted by rank fields; columns `STANDINGS_FIELDS_BY_LEAGUE` (e.g. GP, W, L, D, PTS).

## F6. Game summary
See W5. Matchup info (record, division rank, date/time, venue), Records (Season/Last 5/H2H: Overall, Home, Away), Head to Head stat bars per game (PTS, FT%…, team colours), add ML/Spread/Total picks with best book; left list of the game's trends (Player/Team/SGP).

## F7. Team & player profiles
Team: `/teams/{code}/profile` → Trends in profile mode (team straights, premium parlays), team markets, roster, injuries, games LAST_10. Player: StatsProfile → `/v4/players/{id}` + games + markets + player trends; tabs Player / Parlay / SGP.

## F8. Premium tools
Opponent Defensive Rank, Injury Impact, Starting Lineups, Starting Pitchers (MLB), Weather Report (MLB/NFL): signal-filtered trend paging (09 §6). Redirect if not premium or league lacks tool.

## F9. Prediction Market Hub
09 §7. Needs exchange trade ingestion + aggregation per selection (volume, trades, largest trade, probability, movement over window, cross-exchange split, price history points).

## F10. My Picks (betslip)
- Add legs from any card/price row; dedupe; Over↔Under replacement; grouped by league/game; persisted 1 h in IndexedDB.
- Per-operator analysis (closest alt line if exact missing), `POST /betslip/v2/details` → combined odds; "Place it on" → `POST /betslip/v1/operatorLinks` → deep link (web/iOS/Android).
- Only books in `localizedFeatures.betslip[country]` support pre-filled slips.

## F11. Betslip screenshot import
Upload/paste → base64 JSON → `POST /betslip/v2/imageAnalysis` → matches → trends → imported feed (sessionStorage key) → add all. Server uses OCR/vision model [I].

## F12. Search
Nav search → `/v3/players/search?searchTerm=` & `/v3/teams/search?searchTerm=` → dropdown Player / Team sections → navigate to profile; "no results" state.

## F13. Accounts, preferences
Firebase auth; `/users/v1/setup` creates profile; Profile page edits name/username (availability check), preferred sportsbooks (`preferredProviders`, `confirmedProviders`), odds format (american/decimal/fractional), theme, language, league; subscription section (portal / store links); delete account (`/users/v1/delete`). Update via `POST /users/v1/update {userAttributes}`.

## F14. Subscriptions
Pricing (Free / Annual $59.99 promo from $149.99 / Monthly $14.99), trial CTA → signup → checkout session → Stripe → `/success`. Newsletter variant with `promotionCodeId`. FirstPromoter referral id forwarded.

## F15. SEO pages
`/stats/{L}` & `/odds/{L}` & player slug pages render discovery trends (premium=true, server returns [] anonymously), SGP/cross parlays (limit 2), hit-rates table (odds page), suggested trends from another league (`ucl`/`uel` observed). Client-rendered only → limited SEO value [I].

## F16. Sports chat
09 §8. Min arch: SSE endpoint, LLM with tool calls into trends/stats APIs, auth, per-user rate limiting/cost tracking [I].

## F17. Localization & geo
Country/region → default league, books, features, consent profile, prediction-market access, affiliate offers; language → UI strings + server-localized config.

## F18. Affiliate offers & ads
`affiliateOffers[US-FL][book] = [{title, details, link, actionText, type: FANTASY_SIGNUP|…}]`, ordering `affiliateOrder`, `advertising` tiers; impression tracking via IntersectionObserver (`ad_impression`), clicks `offer_claim`, `affiliate_card_press`, `home_daily_offer_click`, `offer_provider_confirmed`, `operator_click_out`.
