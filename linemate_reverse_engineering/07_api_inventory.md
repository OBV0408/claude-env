# 07 — API Inventory

Base `https://api.linemate.io`. `{L}` = league id. **Status**: [V-live] = called and response observed; [V-src] = found in source only; [V-browser] = seen in the rendered app's network log. Auth column: `opt` = Bearer optional, `req` = required (401 `{"code":401,"message":"Missing or invalid authentication token"}` observed for `/users/v1/current`).

Common query param `preferredProviders=book1,book2,…` filters `market.books` to the user's books. On `trends/straights` it is effectively **required**: omitted → `500 {"code":500,"message":"Error"}` (NFL/EPL/NHL/MLB, verified live).

## Bootstrap / platform
| Method & path | Params | Returns | Status |
|---|---|---|---|
| GET `/api/configuration/v3` | `platform=web` | `{localizedFeatures, leaderboard{L:{filterGroups}}, defaultLeague, localizedDefaultLeague{country:L}, leagues{L:{active,currentSeason,recordType,title,enabled,currentGamesCount,seasonWinningTeamId}}, affiliateOffers{region:{book:[{title,details,link,actionText,type,images}]}}, advertising{region:…}, affiliateOrder[], playbookCampaignId, temporaryPermanentPlacementOperators, brazeEventsLogging[], googleAnalyticsEventsLogging[]}` (543 KB) | V-live |
| GET `/api/localization/v1/getCurrentLocation` | — (IP geo) | `{country:{code,name}, region:{code,name}\|null}` e.g. `{"country":{"code":"US","name":null},"region":null}` | V-live |
| GET `/api/status/v1` | — | 404 at time of test (client tolerates null) | V-live |

## Games & teams
| Method & path | Params | Returns | Status |
|---|---|---|---|
| GET `/api/{L}/v3/games/current` | `recordType`, `format=daily\|weekly` | `Game[]` | V-live |
| GET `/api/{L}/v3/games/upcoming` | same | `Game[]` | V-live |
| GET `/api/{L}/v2/games/current` | `recordType…` | legacy | V-src |
| GET `/api/{L}/v3/games/{gameId}` | — | `Game` ; 404 `{"code":404,"message":"Game X cannot be found"}` | V-live |
| GET `/api/{L}/v3/games/{gameId}/markets` | `levelsToInclude=game,team` | `Market[]` (21 for an NBA game, 1.19 MB incl. alternates) | V-live |
| GET `/api/{L}/v1/games/with` | `playerIds=a,b` | games involving players | V-src |
| GET `/api/{L}/v3/teams` | — | `Team[]` full (NBA 1.58 MB: standings, average/cumulative stats, positionalStats, hitRecords, streak) | V-live |
| GET `/api/{L}/v3/teams/{code}` | — | `Team` | V-browser |
| GET `/api/{L}/v3/teams/{code}/games` | `sortingOrder=DESC`, `timeframe=LAST_5\|MATCHUP\|RANGE_{y1}_{y2}`, `opponent=` | team game logs | V-browser |
| GET `/api/{L}/v4/teams/{teamId}/games` | `timeframe=LAST_10…` | team game logs v4 | V-browser |
| GET `/api/{L}/v3/teams/{code}/roster` | — | `Player[]` | V-live |
| GET `/api/{L}/v3/teams/{code}/injuries` | — | `Injury[]` | V-browser |
| GET `/api/{L}/v3/teams/injuries` | — | `{teamCode: Injury[]}` | V-live |
| GET `/api/{L}/v3/teams/{code}/markets` | `includeGameLevelMarkets=true` | `Market[]` | V-browser |
| GET `/api/{L}/v3/teams/rankings` | `timeframe=SEASON_2026`, `type=offensive\|defensive`, `stat=cumulativeStats.offensive.points`, `order=DESC`, + leaderboard filters | `Team[]` sorted | V-browser |
| GET `/api/{L}/v3/teams/search` | `searchTerm` | `Team[]` | V-src |
| GET `/api/{L}/{v4}/players/rankings` | same pattern as teams | `Player[]` | V-src |

## Players
| Method & path | Params | Returns | Status |
|---|---|---|---|
| GET `/api/{L}/v4/players/{playerId}` | `includeMarkets=true\|false` | `Player` (`info`, `averageStats`, `cumulativeStats`, `gamesTracked`, provider ids, `imageURL` null) | V-live |
| GET `/api/{L}/v4/players/{id}/games` | `sortingOrder`, `timeframe=LAST_5/10/20…\|RANGE_2024_2026` | `PlayerGame[]` (per game: `gameID, timestamp, currentTeam, opposingTeam, isHome, score, opposingScore, averageStats{… per-quarter fields points1q…}`) | V-live |
| GET `/api/{L}/v4/players/{id}/markets` | — | `Market[]` (16 for one NBA player, with alternates) | V-live |
| GET `/api/{L}/v4/players/{id}/record` | filters | hit record | V-src |
| GET `/api/{L}/v4/players/{id}/pitcherMatchups[Record]` | `againstPitcherId` | MLB batter-vs-pitcher | V-src |
| GET `/api/{L}/v3/players/search` | `searchTerm` | `Player[]` | V-live |
| GET `/api/{L}/v3/markets/hitRates` | `timeframe=LAST_10`, `limit`, `outcomes=OVER,COVER,YES`, `oddsFormat`, `preferredProviders` + props filters | `HitRateRow[]` `{level, player, team, opposingTeam, home, hitRecord, outcome, line, bookId, odds, marketId}` | V-live |
| GET `/api/{L}/v3/markets` | `levelsToInclude=player` | all markets (48 MB NBA) | V-live |

## Trends (core product)
| Method & path | Params | Returns | Status |
|---|---|---|---|
| GET `/api/{L}/v1/trends/straights` | `offset, limit, preferredProviders, type=player\|team, markets, outcome, minimumOdds, gameIds, signals, timeframe, splits, team, player, lineType…` | `Trend[]` | V-live |
| GET `/api/{L}/v1/trends/straights/{trendId}` | — | `Trend` (15 KB) | V-live |
| GET `/api/{L}/v1/trends/straights/trending` | `preferredProviders` | `{"Most bet on":Trend[], "Most searched":Trend[], "{AWAY} @ {HOME}":Trend[]}` | V-live |
| GET `/api/{L}/v1/trends/parlays` | `parlayType=SAME_GAME\|CROSS_GAME`, `offset, limit`, filters | `Parlay[]` | V-live |
| GET `/api/{L}/v1/trends/parlays/preview` | `parlayType, markets=…, limit=4` | preview parlays (home) | V-browser |
| GET `/api/{L}/v4/players/{id}/trends/straights`, `/trends/parlays?parlayType=` | `preferredProviders` | player-scoped trends | V-browser |
| GET `/api/{L}/v3/teams/{code}/trends/straights`, `/trends/parlays` | | team-scoped | V-browser |
| GET `/api/{L}/v3/players/{id}/trends/parlays` | `parlayType` | | V-src |
| GET `/api/{L}/v1/discovery/preview/straights` | `preferredProviders` | `{groups, narratives}` (null for anon) | V-live |
| GET `/api/{L}/v1/discovery/trends` | `limit, premium` | `[]` for anon | V-live |
| GET `/api/{L}/v1/discovery/cards` | `premium=true`, `cardGroup=ALTERNATES` | `[]` for anon | V-live |
| GET `/api/{L}/v1/discovery/players/{id}/cards` | `premium` | | V-src |
| GET `/api/{L}/v1/prediction/trends` | `limit, sortBy=volume\|largestTrade\|priceMovement\|marketSplit\|tradeCount, exchanges` | `PredictionTrend[]` | V-live |

## Betslip / operators
| Method & path | Body | Returns | Status |
|---|---|---|---|
| POST `/api/betslip/v1/operatorLinks` | `{operator, operatorOutcomeData[], location:{country:{code},region:{code}}}` | `{ios, android, web}` deep links with legs pre-filled | V-src |
| POST `/api/betslip/v2/details` | `{operators:{book:{legs:[{line,outcome,providerData}]}}, location}` | `{operators:{book:{…combined odds/links}}}` | V-src |
| POST `/api/betslip/v2/imageAnalysis?preferredProviders=` | `{base64}` | `{matches:[…legs]}` | V-src |
| POST `/api/imageAnalysis/v1?preferredProviders=&supportedActions=` | `{base64}` | `{action, data}` | V-src |

## Users & payments (Bearer required)
| Method & path | Notes | Status |
|---|---|---|
| GET `/api/users/v1/current` | → userAttributes `{uuid, email, username, firstName, lastName, accessLevel, purchasePlatform, preferredProviders[], confirmedProviders[], preferredOddsFormat, preferredLineFormat, preferredLeague, socialMediaSheetsConfiguration, …}` ; `code:404` → treated as no profile | V-live (401 anon) / src |
| POST `/api/users/v1/setup?sendEmailVerification=false` | `{firstName, lastName, username}` after Firebase signup | V-src |
| GET `/api/users/v1/checkUsernameAvailability?username=` | | V-src |
| POST `/api/users/v1/update` | `{userAttributes:{…}}` | V-src |
| PUT `/api/users/v1/sendEmailVerificationCode?email=` · PUT `/api/users/v1/verifyEmail?email=&hash=` | | V-src |
| `/api/users/v1/delete` | account deletion | V-src |
| GET `/api/payment/v1/checkout?id={priceId}&origin=&clientReferenceId=&promotionCodeId=` | → `{redirect}` Stripe Checkout | V-src |
| GET `/api/payment/v1/portal` | → `{redirect}` Stripe portal | V-src |
| legacy `/api/users/{setup,checkUsernameAvailability,verifyEmail,sendEmailVerificationCode}` (unversioned) | used by old `/authentication` page | V-src |

## Chat (linemate.io origin)
POST `/api/chat` — see 06/09. GET → 404 JSON.

## Core schemas (from live responses)
```ts
type Odds = { american: number; decimal: number; fractional: string };
type Outcome = { value: number|null; odds: Odds; operatorData: Record<string,string> };
type BookOutcomes = { current: Outcome; opening: Outcome|null; alternates: Record<string,Outcome> };
type Market = {
  type: 'OVER_UNDER'|'EVENT'|'YES_NO'|...; level: 'player'|'team'|'game';
  name: string;              // POINTS, ASSISTS_PLUS_REBOUNDS, SPREAD, MONEY_LINE, GAME_TOTAL, DOUBLE_DOUBLE, ASSISTS_1Q …
  marketId: string;          // "nba:v1:<sha256>"
  books: Record<BookId, {over?,under?,cover?,draw?,yes?,no?: BookOutcomes|null}>;
  pregameAverages; providerData; gameId; player; team; opposingTeam; isHome: boolean };
type HitRecord = { games; hits; pushes; misses; hitRate: number /*0-100*/; average: number };
type Signal = { type: 'RECENT_FORM'|'HEAD_TO_HEAD'|'HOME_SPLIT'|'AWAY_SPLIT'|'OPPONENT_RANK'|'INJURY_IMPACT'|'STARTER'|'WEATHER'|'VERSUS_STARTING_PITCHER'|'CTA';
  description: string; annotation: string /* "86%" | "27th" */; summary: boolean; hitRecord?: HitRecord;
  injuryReport?: Injury; lineupStatus?: 'Expected'|...; positional?: boolean; rankDescription?; impact?: 'positive'|'negative'; pitcher? };
type Trend = { id: string /*64 hex*/; gameId; timestamp; type: 'player'|'team'; player?; team; opposingTeam;
  market: Market; line: number|null; outcome: 'over'|'under'|'cover'|'yes'|...; home: boolean; alternate: boolean;
  signals: Signal[]; featuredProvider: string|null; impactingInjuries? };
type Parlay = { id; gameId; homeTeam; awayTeam; narratives: string[]; timestamp; insights:{description,annotation}[];
  legs: (Trend-like & {book, trendId})[]; crossTeam; crossGame; featuredProvider; signals: Signal[] };
type PredictionTrend = { selectionId; league; market: Market; outcome; line;
  aggregateTradeMetrics: Metrics; exchangeTradeMetrics: Record<'polymarket'|'kalshi'|'novig', Metrics>; observedAt; exchange };
type Metrics = { volume; tradeCount; largestTrade; probability /*0-1*/; priceMovement; marketSplit; priceMovementPoints: {timestamp, probability}[] };
type Game = { id /*YYYYMMDD-AWAY-HOME*/; srGameId; providerIds{opta,statsPerform,sportradar,sportradarGlobal}; type; season; timestamp; status: 'SCHEDULED'|…;
  homeTeamCode; awayTeamCode; tags; markets; showcase; venue{id,name,city}; homeTeamData: TeamGameData; awayTeamData: TeamGameData };
type TeamGameData = { info: TeamInfo; odds:{spread,total,lines:{american|decimal|fractional:{moneyLine,spread,totalOver,totalUnder}}};
  outcome; winPercentage: number; matchupGrades:{shooting,rebounding,points: 'A'..'F'}; tags: string[] /*"Good Form","Matchup Owner"*/;
  insights:{bettingSnapshot: string[]}; summaryTags:{title,insight,type:'positive'|'neutral'|'negative'}[];
  players:{info,props}[]; injuries: Injury[]; rankings:{against:Record<stat,rank>, for:Record<stat,rank>}; lineup:{confirmed, players[]} ; situationalRecords; … };
type Injury = { playerId; firstName; lastName; fullName; position; teamId; teamCode; injury: string; status: 'OUT'|'QUESTIONABLE'|…; impactsTrends: boolean; impactedTrends };
```
Raw sample responses were kept locally during research (not committed: third-party data).
