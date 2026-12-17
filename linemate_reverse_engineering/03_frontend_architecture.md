# 03 — Frontend Architecture

## Build & delivery [V]
- **Create React App** (react-scripts / webpack 5): `static/js/main.[hash].js` (3.36 MB minified), `static/css/main.[hash].css` (405 KB), 8 lazy chunks (`408` = SportsChat + its CSS; others are vendor splits), `asset-manifest.json`, `REACT_APP_*` env vars inlined at build time.
- **Source maps published** for every file (`*.js.map`, 11.7 MB main) — full original source recoverable.
- `index.html` is 1.8 KB: `<base href="/">`, Inter from `rsms.me/inter/inter.css`, **Bootstrap 4.3.1 CSS** from stackpath CDN (legacy, used for a few utilities/grid), `<div id="root">`, body class `push`. No SSR, no prerender — crawlers get the empty shell [V]. Per-page `<title>`/meta set client-side via `react-helmet-async` / `document.title`.
- `/service-worker.js` (77 bytes) only does `importScripts('https://js.appboycdn.com/web-sdk/6.5/service-worker.js')` → Braze web push; no offline caching [V].
- Build-time env: `REACT_APP_API_HOST=https://api.linemate.io`, `REACT_APP_FIREBASE_API_KEY`, `REACT_APP_FIREBASE_AUTH_DOMAIN=linemate-321320.firebaseapp.com`, `REACT_APP_AMPLITUDE_API_KEY`, `REACT_APP_BRAZE_API_KEY`, `REACT_APP_BRAZE_SDK_ENDPOINT=sdk.iad-07.braze.com`, `REACT_APP_GA`, `REACT_APP_SENTRY_DSN`, `REACT_APP_SENTRY_TRACES_SAMPLE_RATE`, `REACT_APP_VERSION`, `REACT_APP_BUILD`, `REACT_APP_CHAT_API_URL` (unset → `/api/chat`). (Client keys are public by design; not reproduced here.)

## Source layout (recovered) [V]
```
src/
  index.js                 createRoot + Sentry.ErrorBoundary + SW register
  i18n.js                  i18next init (en, de, es, fr, it, pt)
  components/App.jsx       1,322-line class component: boot, global state, router
  components/*.jsx/.scss   ~60 UI components (see 04)
  pages/*.jsx/.scss        ~35 pages
  pages/seo/StatsPage.jsx  SEO landing pages
  chat/*.js                sports-chat client (SSE)
  hooks/useImpressionTracker.js  IntersectionObserver ad impressions
  analytics.js marketing.js sentry.js privacy.js third-party-debug.js
  database.js              IndexedDB wrapper
  location.js              geo lookup + cache
  react-web-constants.js react-web-utils.js
  linemate-react-common/src/   SHARED with mobile app (React Native):
     constants.js (15k lines: leagues, markets, stat templates, books)
     util.js (2k) betting-utils.js (1.3k) gameday-utils.js filter-config.js
     network-utils.js core-utils.js localization/locales/{en,de,es,fr,it,pt}/*
```
Mixed paradigms: older pages are **class components** with `static contextType`, newer ones (InjuryImpact, StartingLineups, SportsChat, PredictionMarkets) are **function components with hooks**.

## Boot sequence (App.componentDidMount) [V]
```mermaid
sequenceDiagram
  participant B as Browser
  participant App
  participant IDB as IndexedDB LinemateLocalStorageDb/default
  participant API as api.linemate.io
  participant FB as Firebase Auth
  B->>App: render (shows only PrivacyNotice until ready)
  App->>App: install global fetch proxy (adds Linemate-Client-* headers + Bearer token for API_HOST)
  App->>FB: authStateReady(), onAuthStateChanged
  FB-->>App: user? -> GET /api/users/v1/current (Bearer) -> userAttributes
  App->>IDB: open; read 'configuration' (TTL 1h, version 2, language)
  alt cache miss/expired
    App->>API: GET /api/configuration/v3?platform=web
    App->>IDB: store {version, language, expiration:+1h, value}
  end
  App->>IDB: read 'location' (TTL 1h) else GET /api/localization/v1/getCurrentLocation (4s timeout)
  App->>API: GET /{league}/v3/games/current, /v3/games/upcoming, /v3/teams (parallel)
  App->>IDB: read 'betslip' (TTL 1h)
  App->>App: CookieConsent.run(policy by location) -> boot Sentry/GA/Amplitude/Braze per consent
  App-->>B: render Router once configuration && authStateReady && userInitialized
```
Until those three flags are true, the app renders nothing but the privacy notice (blank page = the loading state).

## Global state [V]
Single React Context (`GlobalContext`) provided by `App` — no Redux/MobX/React-Query. Value:
`league, user (Firebase), userAttributes, setUserAttributes, configuration, location, theme, updateTheme, tab (derived from URL), cookies (react-cookie), currentGames, upcomingGames, localizedCountryProviders, localizedRegionProviders, resolvedPreferredProviders, betslipProviders, betslip, addLegsToBetslip, removeLegsFromBetslip, clearBetslip, enabledFeatures (Set), amplitudeInstance, marketingConsentGranted, teams`.
Pages keep their own local state (`this.state` / `useState`) for lists, filters, selections.

**Localized feature flags**: `configuration.localizedFeatures` keys (`betslip`, `preferredProviders`, `preferredProvidersV2`, `locationSelection`, `exchanges`, `locationServices`) are each an array of country codes or a dict keyed by country/region; a feature is enabled if the user's country is in it → `enabledFeatures` Set.

**Preferred providers** = `userAttributes.preferredProviders` if set, else `configuration.localizedFeatures.preferredProvidersV2[country]` filtered to books known in `SPORTSBOOKS_CONFIG`. This list is passed as `preferredProviders=` on most trend queries, so the server returns only odds from the user's books.

## Routing [V]
React Router **v5** (`Router history={createBrowserHistory()}`, `Switch`, `Route`, `Redirect`). Routes generated per league via `Object.keys(SUPPORTED_LEAGUES).flatMap(...)`. Many internal navigations use plain `<a href>` / `window.location.href` (full reloads), not `history.push` — e.g. nav tabs, tool redirects, trend links. League is derived from the first path segment (`determineLeague()`), the active nav tab from path keywords (`determineTab()`).

## Data fetching [V]
- Raw `fetch` everywhere; **global monkey-patch** `installFetchProxy()` replaces `window.fetch`: for URLs starting with `API_HOST` it merges headers `Linemate-Client-Platform: web`, `Linemate-Client-Version`, `Linemate-Client-Build`, `Linemate-Client-Country`, `Linemate-Client-Locale`, and `Authorization: Bearer <Firebase ID token>` when signed in; annotates errors with endpoint/method/phase; optional timing reporter.
- Helper `jsonOrDefault(response, default)` swallows non-OK/parse failures → components render empty states instead of errors.
- Pagination: `offset` + `limit` (20 on Trends, 50 on tools; tools loop until a short page). "End reached" when `page.length < limit`.
- Abort: `AbortController` in Leaderboard and Chat.
- No request dedupe/caching beyond IndexedDB for config/location/betslip; API responses carry `cache-control: no-cache, no-store`.

## Client persistence [V]
| Store | Key | Content | TTL |
|---|---|---|---|
| IndexedDB `LinemateLocalStorageDb` v1, store `default` | `configuration` | config JSON + language | 1 h |
| 〃 | `location` | `{country:{code,name}, region:{code,name}}` | 1 h |
| 〃 | `betslip` | My Picks state (legs, canonicalLegs, groupedLegs, analyzedLegs, preProcessedBetslipDetails) | 1 h |
| localStorage | `theme`, `language`, `featureVersion`, odds pref | | |
| sessionStorage | imported-trends keys (betslip image import) | | session |
| cookies | `_fprom_tid` (FirstPromoter), cookie-consent cookie (vanilla-cookieconsent), Firebase in IndexedDB | | |

## i18n [V]
i18next + react-i18next; locales `en de es fr it pt` from shared lib + web overrides deep-merged. Initial = localStorage `language` → browser language → `en`. Changing language dispatches `linemate-language-changed` → App refetches configuration (server localizes strings by `Linemate-Client-Locale`).

## Theming [V]
`.theme-light` / `.theme-dark` classes with CSS custom properties (see 05). Preference: Match System / Light / Dark (`getTheme`/`setTheme` in react-web-utils, persisted in localStorage; `?theme=dark|light` overrides and persists; an invalid stored value crashes the app — see 16). Icons recoloured via CSS `filter` tokens (`--color-fig-*-filter`) because SVGs are `<img>`.

## Error handling [V]
`Sentry.ErrorBoundary` fallback "Something went wrong." (only if functional consent → Sentry initialised). Network errors mostly `console.log` + empty UI. Chat has explicit user-facing error strings.
