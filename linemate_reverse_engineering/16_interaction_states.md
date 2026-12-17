# 16 — Interaction States & Cross-League Sampling

Captured 2026-12-17 with headless Chromium 1440×900, anonymous (logged-out) session. Screenshots in `screenshots/states/`. Labels: [V] observed live, [I] inferred.

## Navigation menus

| State | Screenshot | Contents (verbatim, anonymous, NBA) |
|---|---|---|
| Tools ▾ (hover) | `nav_tools_dropdown.png` | Props · Stats · Standings · **Advanced Tools** *(Linemate+ badge)*: Opponent Defensive Rank · Starting Lineups · Injuries [V] |
| Prediction Market Hub ▾ (hover) | `nav_prediction_dropdown.png` | Most Volume · Largest Trades · Biggest Movers · Markets Split · Most Activity [V] |
| League selector (click) | `nav_league_selector.png` | League list popover [V] |

Menus open on **hover** (desktop), not click [V]. The Advanced Tools items link to premium routes that redirect anonymous users to `/{league}` (see 02) [V].

## Trends list

| State | Screenshot | Notes |
|---|---|---|
| Loading (700 ms after navigation commit) | `loading_trends_700ms.png` | Skeleton/blank shell before `trends/straights` resolves [V] |
| Player / SGP / Team tabs | `trends_sgp_tab.png`, `trends_team_tab.png` | Tab switch re-queries (`trendTypes=PLAYER|TEAM`, parlays endpoint for SGP) [V network] |
| Filter dialog | `trends_filter_dialog.png` | Modal (`role=dialog`), closed with Escape [V] |

Filter dialog contents (NBA, verbatim) [V]:
- **Filters**: Alternate Lines (toggle) · Display Games (`All Games` or a single game) · O/U (`Over+Under` / `Over` / `Under`)
- **Bet Types**: All Bet Types, Points, Assists, Rebounds, 3PTM, Steals, Turnovers, Blocks, REB+AST, PTS+AST, PTS+REB, PTS+AST+REB, STL+BLK, Double Double, Triple Double, 1Q Points, 1Q Assists, 1Q Rebounds
- **Trends** (signals): All Trends, Recent Form, Head to Head, Home/Away Splits, Opponent Rank, Injury Impact, Starter
- **Apply** button (filters are staged, not live) [V]

Mapping to API params [V network + src]: Alternate Lines → `lineTypes=MAIN|ALTERNATE`; O/U → `outcomes=OVER,YES,COVER` / `UNDER,NO`; Trends → `signals=…&sortBySignals=…`; Bet Types → `markets=…`.

## Theme

`dark_home.png`, `dark_trends.png`: loaded with `?theme=dark` → `<html class="theme-dark">`, body background `rgb(17,17,19)`, and the value is persisted to `localStorage.theme = "dark"` [V].

Theme resolution (`react-web-utils.js` `getTheme`) [V src]: `?theme=` query param (validated against `{dark, light}`, lower-cased) → `localStorage.theme` (**not validated**) → `prefers-color-scheme`. `setTheme` writes `document.documentElement.className = "theme-" + name`. The avatar menu's segmented control (light/dark icons) calls the same path and dispatches a `themeChange` CustomEvent [V src].

**Bug found** [V]: an invalid stored value (tested: `localStorage.theme = "Dark"`) produces `theme-Dark`, matches no CSS, and the app falls into its error boundary: a blank page reading "Something went wrong." (`invalid_theme_crash_home.png`, `invalid_theme_crash_trends.png`). A reimplementation should validate the stored value the same way the query param is validated.

## Other pages

| State | Screenshot | Notes |
|---|---|---|
| Matchup summary → Head to Head records tab | `summary_records_h2h.png` | Client-side tab, no new request observed [I] |
| Prediction Market Hub → Biggest Movers | `prediction_biggest_movers.png` | Polymarket embeds load from `embed.polymarket.com` (blocked in this sandbox, so iframes are blank in the screenshot) [V] |
| 404 (stale sitemap URL `/nba/leaderboard`) | `notfound_sitemap_url.png` | "Page not found — The page you are looking for doesn't exist or may have been moved." Buttons: Go to Home · Explore Trends · Contact Support. HTTP status is 200 (SPA fallback) [V] |

## Not captured (attempts failed) [U]
- **Add to My Picks → My Picks drawer**: the add control is not a plain button/text target; locators timed out.
- **Search results dropdown**: no clickable `input` on first paint at 1440px (search likely opens from an icon).
- **Kalshi provider chip** on Biggest Movers: the chip text was not clickable as matched.
- Third-party hosts `js.appboycdn.com` (Braze SDK) and `embed.polymarket.com` were blocked by this sandbox's network policy, so Braze in-app messages and Polymarket iframes are absent from all screenshots.

## Cross-league trend sampling [V live, 2026-12-17]

`GET /api/{league}/v1/trends/straights?limit=40&trendTypes=PLAYER|TEAM&preferredProviders=…`

**`preferredProviders` is effectively required**: omitting it returns `500 {"code":500,"message":"Error"}` for every league tested [V].

| League | Player markets seen | Team markets seen | Signals seen |
|---|---|---|---|
| NFL | PASSING_YARDS, PASSING_YARDS_1Q, PASSING_ATTEMPTS, PASSING_TOUCHDOWNS, RECEIVING_YARDS, RECEIVING_YARDS_1Q, RECEPTIONS, RUSHING_YARDS, RUSHING_PLUS_RECEIVING_YARDS, FIELD_GOALS_MADE, EXTRA_POINTS_MADE, KICKING_POINTS | MONEY_LINE(_1Q/_1H), SPREAD(_1Q/_1H), TEAM_TOTAL(_1Q/_1H) | RECENT_FORM, HEAD_TO_HEAD, HOME_SPLIT, AWAY_SPLIT |
| EPL | SHOTS, SHOTS_ON_TARGET, TACKLES, CARDS, GOAL_OR_ASSIST | MONEY_LINE, SPREAD, TEAM_TOTAL, CORNERS, SHOTS_ON_TARGET | same four |
| NHL | POINTS, ASSISTS, SHOTS_ON_GOAL, POWERPLAY_POINTS | MONEY_LINE, SPREAD, TEAM_TOTAL, GAME_TOTAL | same four |
| MLB | — (empty: off-season) | — | — |

Market `type` values seen: `OVER_UNDER` (props/totals), `EVENT` (moneyline/spread, outcome `cover`), `EVENT_OVER` (yes-type event props like GOAL_OR_ASSIST). Outcomes are lowercase in trend payloads (`over`, `under`, `cover`) [V]. Only 40-item samples — absence of a market here does not mean it is unsupported (see 08 for the source-derived full lists) [I].
