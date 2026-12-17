# 02 — Complete Sitemap

Source of truth: React Router v5 `<Switch>` in `components/App.jsx` (≈lines 983–1311) [V]. Server returns the same 1828-byte `index.html` for **every** path (SPA fallback; even `/assets/team-logos/` and unknown paths → 200) [V], so 404s are client-rendered.

`{league}` ∈ keys of `SUPPORTED_LEAGUES`: `mlb nba wnba ncaab nfl ncaaf afl nrl nhl fifa-world-cup brazil-serie-a mls bundesliga epl laliga ligue1 seriea ucl uel eredivisie primera-lpf liga-portugal liga-mx`. Leagues with `configuration.leagues[x].enabled=false` hit `RetiredLeagueRedirect` → `/{localizedDefaultLeague[country] || defaultLeague}` (currently `nfl`; GB/IE→`epl`, ES→`laliga`, IT→`seriea`, FR→`ligue1`, BR→`brazil-serie-a`, DE→`bundesliga`) [V].

## Global routes
| Path | Renders | Notes |
|---|---|---|
| `/` | redirect → `/{league}` (keeps query string) | default league from config/location |
| `/login` | Login | `?origin=` return path; Google, Apple, email/password |
| `/signup` | Signup | `?origin=`, `?checkout={stripePriceId}`, `?promotionCodeId=` |
| `/password-reset` | ForgotPassword | |
| `/authentication` | legacy AuthenticationPage (login/signup tabs, `?tab=`, `?checkout=`) | |
| `/authentication/action` | Firebase action handler (reset password / verify) | |
| `/verify-email` | VerifyEmailPage `?email=&code=` | |
| `/profile` | Profile/settings | `/preferences` → redirect here |
| `/pricing` | Pricing | `/paywall` → redirect; `?origin=newsletter` shows annual only w/ promo |
| `/manage-subscription` | ManageSubscription | |
| `/success` | PurchaseSuccessPage | post-Stripe return |
| `/glossary` | Glossary | |
| `/support` | Support (mailto support@linemate.io) | |
| `/privacy`, `/terms`, `/responsible-gambling` | legal | `/privacy?preferences=1#privacy-choices` opens consent modal; `/privacy-choices` → same |
| `/download` | app download | `/download-w2a` (web-to-app variant, no nav) |
| `/mobile` | MobileLandingPage (marketing) | width-redirect logic exists but is commented out |
| `/affiliate`, `/affiliate/offer` | redirect handlers to operators | |
| `/generate-trend` | GenerateTrend (internal social-card generator) | |
| `/picks`, `/bonuses` | redirect → `/` (features parked) | a "Bonuses ▾" nav menu exists but is commented out |
| `*` | NotFound (404 page) | |

## Per-league routes
| Path | Component | Gate |
|---|---|---|
| `/{league}` | Home | — |
| `/{league}/gameday` | → `/{league}` | |
| `/{league}/trends` | Trends | query: `feed` (base64 JSON custom feed), `tab`, `tabs`, `index`, `profile`, `selectedId` |
| `/{league}/summary`, `/{league}/summary/{gameID}`, `/{league}/games/{gameID}/summary` | GameSummary | gameID format `YYYYMMDD-AWAY-HOME` e.g. `20261216-UTA-CHI` |
| `/{league}/cheatsheets/{prop}` | CheatSheet (social image template) | internal |
| `/{league}/prediction-markets/{tool}` | PredictionMarkets; tool ∈ `most-volume largest-trades biggest-movers markets-split most-activity` (`?selectedId=`) | US location or superuser |
| `/{league}/tools/chat` | SportsChat (lazy chunk 408) | login → else `/login` |
| `/{league}/tools/props` | Props | |
| `/{league}/tools/stats` | Leaderboard | |
| `/{league}/tools/standings` | Standings | |
| `/{league}/tools/opponent-defensive-rank` | OpponentDefensiveRank | premium + league supports `opponent_rank` |
| `/{league}/tools/starting-lineups` | StartingLineups | premium + `starting_lineups` |
| `/{league}/tools/injury-impact` | InjuryImpact | premium + `injury_impact` |
| `/{league}/tools/starting-pitchers` | StartingPitchers | premium (MLB) |
| `/{league}/tools/weather-report` | WeatherReport | premium + `weather_report` (MLB, NFL) |
| `/{league}/teams/{teamCode}/profile` | Trends in profile mode for team | |
| `/{league}/players/{playerId}` and `/players/{playerId}/profile` | StatsProfile | |
| `/{league}/profile/{teamCode}/{playerId}` | ProfileWorkstation | |
| `/{league}/socials` | Socials (internal social-media sheet tool) | **superuser only** (route not registered otherwise) |
| `/stats/{league}` | StatsPage type=league (SEO) | |
| `/stats/{league}/players/{slug}--{id}` | StatsPage type=player (SEO) | |
| `/odds/{league}` | StatsPage type=odds (SEO) | |

Observed [V]: anonymous visits to the premium tools render `/{league}` (client `window.location.replace`). MLB tools also redirected because user not premium.

## Navigation menus [V]
Top bar: logo → `/{league}` · league selector (dropdown) · **Home** · **Trends** · **Tools ▾** (Props, Stats, Standings; "Advanced" section: Opponent Defensive Rank, Starting Pitchers, Starting Lineups, Weather Report, Injury Impact — filtered by league's `advancedTools` (observed live for anonymous NBA: Props · Stats · Standings · Advanced Tools [Linemate+]: Opponent Defensive Rank · Starting Lineups · Injuries), lock icon / `href="#"` for non-premium; Chat) · **Prediction Market Hub ▾** (5 tools) · search (players/teams) · **Log in** · **Start free trial** (→ `/signup?origin=/pricing`); logged-in: avatar menu (Profile settings, Theme, Log out).
Footer: Twitter/X, TikTok, Instagram, YouTube, Download, Pricing, Privacy, Privacy choices, Terms, support mail, Responsible gambling.

## sitemap.xml (served) [V]
Lists `/`, legal pages, `/login`, `/signup`, `/pricing`, and for each of mlb/nba/wnba/nfl/ncaaf/... : `/{l}/`, `/{l}/home`, `/{l}/trends`, `/{l}/props`, `/{l}/summary`, `/{l}/leaderboard`. **Stale**: `/{l}/home`, `/{l}/props`, `/{l}/leaderboard` are not routes in the current router → render NotFound. `robots.txt`: allow all.
