# 08 — Sports Data Systems

## Leagues [V]
`configuration.leagues` (server, live 2026-12-17) × `SUPPORTED_LEAGUES` (client):

| League | Sport | Schedule | Live status | Advanced tools | Quarter props |
|---|---|---|---|---|---|
| nfl | Football | weekly | active, 16 games | injury_impact, opponent_rank, weather_report | yes |
| ncaaf | Football | weekly | active (PLAYOFF), 25 | injury_impact, opponent_rank | yes |
| nba | Basketball | daily | active, 13 | starting_lineups, injury_impact, opponent_rank | yes |
| wnba | Basketball | daily | off-season | same as nba | yes |
| ncaab | Basketball | daily | active, 44 | same as nba | no |
| mlb | Baseball | daily | off-season | opponent_rank, starting_pitchers, weather_report | no |
| nhl | Hockey | daily | active, 4 | injury_impact, opponent_rank | no |
| afl | Australian football | weekly | off-season | opponent_rank | no |
| nrl | Rugby league | weekly | off-season | opponent_rank | no |
| epl, laliga, bundesliga, seriea, ligue1, eredivisie, liga-portugal, mls, brazil-serie-a, primera-lpf, liga-mx, ucl, uel | Soccer (`createSoccerLeagueConfig`) | weekly | enabled | starting_lineups, injury_impact, opponent_rank | no |
| euro, fifa-world-cup, belgian/turkish/czech/scottish/austrian/swiss/greek/danish leagues, domestic cups, CONCACAF/CONMEBOL | Soccer | — | `enabled:false` (server-side config ready) | | |

Soccer leagues grouped as tournament (`fifa-world-cup`), in-year seasons (brazil-serie-a, mls, primera-lpf, liga-mx) and cross-year seasons (others). Display rules per league: `teamDisplayName: city_name | name_only`.

## Markets (bet types) [V]
Player props — examples per league (`PLAYER_BET_TYPE_ID_TO_NAME_BY_LEAGUE`, observed trends):
- **NBA** (verified in live market data): POINTS, REBOUNDS, ASSISTS, THREE_POINTS_MADE, STEALS, BLOCKS, TURNOVERS, STEALS_PLUS_BLOCKS, POINTS_PLUS_REBOUNDS, POINTS_PLUS_ASSISTS, ASSISTS_PLUS_REBOUNDS, POINTS_PLUS_ASSISTS_PLUS_REBOUNDS, DOUBLE_DOUBLE, TRIPLE_DOUBLE (seen on Props page), POINTS_1Q, ASSISTS_1Q, REBOUNDS_1Q. Game/team: GAME_TOTAL, MONEY_LINE, SPREAD, TEAM_TOTAL each with `_1Q` and `_1H` variants.
- **NFL/NCAAF**: ANYTIME_TOUCHDOWN, PASSING_YARDS, PASSING_TOUCHDOWNS, RECEIVING_YARDS, RECEPTIONS, RUSHING_YARDS, … (+ quarter props).
- **MLB**: HITTER_HITS, HITTER_RUNS, HITTER_RUNS_BATTED_IN, HITTER_HOME_RUNS, HITTER_TOTAL_BASES, HITTER_SINGLES/DOUBLES/TRIPLES, HITTER_STOLEN_BASES, HITTER_HITS_PLUS_RUNS_PLUS_RUNS_BATTED_IN, HITTER_STRIKEOUTS, PITCHER_STRIKEOUTS, PITCHER_OUTS, PITCHER_HITS_ALLOWED, PITCHER_EARNED_RUNS, PITCHER_WALKS_ALLOWED.
- **NHL**: POINTS, ANYTIME_GOAL_SCORER, ASSISTS, SHOTS_ON_GOAL, POWERPLAY_POINTS, BLOCKED_SHOTS, GOALS_ALLOWED, SAVES, SHUTOUT.
- **Soccer**: GOALS, ASSISTS, SHOTS, SHOTS_ON_TARGET (+ team TEAM_TOTAL).
- **AFL**: ANYTIME_GOAL_SCORER, DISPOSALS, MARKS, TACKLES. **NRL**: ANYTIME_TRY_SCORER, TRIES.
Team/game markets: MONEY_LINE, SPREAD, GAME_TOTAL, TEAM_TOTAL (+ draw for soccer). Market `type`: OVER_UNDER | EVENT (cover) | YES_NO; outcome types `OVER_UNDER`, `COVER`, `COVER_YES`, `YES_NO`.

### Live cross-league sample (2026-12-17) [V]
Markets actually returned by `trends/straights` (40-item samples): **NFL** player PASSING_YARDS(_1Q), PASSING_ATTEMPTS, PASSING_TOUCHDOWNS, RECEIVING_YARDS(_1Q), RECEPTIONS, RUSHING_YARDS, RUSHING_PLUS_RECEIVING_YARDS, FIELD_GOALS_MADE, EXTRA_POINTS_MADE, KICKING_POINTS; team MONEY_LINE/SPREAD/TEAM_TOTAL each with _1Q/_1H. **EPL** player SHOTS, SHOTS_ON_TARGET, TACKLES, CARDS, GOAL_OR_ASSIST; team MONEY_LINE, SPREAD, TEAM_TOTAL, CORNERS, SHOTS_ON_TARGET. **NHL** player POINTS, ASSISTS, SHOTS_ON_GOAL, POWERPLAY_POINTS; team MONEY_LINE, SPREAD, TEAM_TOTAL, GAME_TOTAL. **MLB** empty (off-season). Details in 16.

## Sportsbooks / exchanges [V]
Client `SPORTSBOOKS_CONFIG` (54): bet365, bet99, betfred, betmgm, betr, betrpicks, betrivers, betway, caesars, chalkboard, dabble, draftkings, fanatics, fanduelpredicts, pinnacle, pointsbet, prizepicks, prolineplus, prophetx, sleeper, sportsillustrated, underdog, wynnbet, sportsbet, tab, thescore, unibet, novig, betano, betfair, betfairexchange, betsson, betvictor, bwin, codere, espnbet, hardrock, ladbrokes, leovegas, midnite, miseojeu, neds, picklebet, sportsinteraction, tonybet, williamhill, polymarket, stadiumlive, onyxodds, fliff, rebet, thrillzz, kalshi, rollcard.
Default US preferred list (config `preferredProvidersV2.US`): betmgm, betrivers, betrpicks, fanduel, caesars, dabble, draftkings, fanatics, hardrock, novig, prizepicks, prophetx, sleeper, underdog, onyxodds, rebet, fliff, thescore, bet365, kalshi, williamhill. Overridable per US state (`US-AZ`, …) and per country (CA, AU, GB, IE, DE, ES, FR, IT).
Books supporting **pre-filled betslip deep links** (US): betmgm, caesars, draftkings, fanduel, sleeper, prizepicks, novig, bet365, hardrock, fanatics. Each outcome carries `operatorData` (book-native ids: `selectionId`, `outcomeId`, `eventId`+`marketId`) used to build those links server-side.

## Statistical data [V]
- **Team** (`/v3/teams`): standings (conference/division/league/group ranks, W-L-(D/OTL), win%), `averageStats` & `cumulativeStats` split `offensive`/`defensive`, `positionalStats[pos].average|cumulative.offensive|defensive` (what each position scores against this team — powers Opponent Defensive Rank), `hitRecords` (ATS, totals over, home/away ATS…), `streak`, `gamesTracked`.
- **Game** (`/v3/games/*`): odds snapshot, `winPercentage` (model/implied — see 09), `matchupGrades` A–F (shooting, rebounding, points), `rankings.for/against` per stat (1 = best), narrative `bettingSnapshot` strings, `summaryTags`, injuries, projected/confirmed lineups, venue.
- **Player** (`/v4/players/*`): bio (height, weight, birthplace, number, position), season average & cumulative stats incl. advanced (TS%, eFG%, usage%), per-quarter splits, game logs with score context.
- **Injuries**: status (OUT, …), injury body part/“Rest”, `impactsTrends` flag linking to injury-impact signals.

## Data providers [V ids / I contracts]
- **Sportradar**: `srGameId`, `SRID` (`sr:team:3422`), `SRGUID`, `providerIds.sportradarGlobal` on US leagues.
- **Opta**, **Stats Perform**: `optaId`, `statsPerformId` fields (soccer).
- **Sleeper**: `sleeperId` on players (likely ID mapping for Sleeper picks app).
- Odds: per-book native ids imply direct book feeds or an aggregator [U which].
- Prediction markets: Polymarket, Kalshi, Novig trade-level data (volume, trade count, largest trade, price history).

## Time model
Game ids encode **US-local date** (`20261216-UTA-CHI` for a 2026-12-17T01:00Z tip-off). Seasons: `currentSeason` = start year label (NBA 2026 = 2026-27; UI shows "26-27 Season"); timeframe tokens `SEASON_2026`, `RANGE_2024_2026`, `LAST_N`, `MATCHUP`. Schedule format `daily` (NBA/NHL/MLB) vs `weekly` (NFL/soccer).

## Refresh
See 06: no client polling; server batch cadence ~tens of minutes for prediction data [I]; odds `current` values update between reloads [I].
