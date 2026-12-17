# 12 — Technology Stack

| Layer | Technology | Version / detail | Evidence |
|---|---|---|---|
| Framework | React | 18.3.1 (`createRoot`, StrictMode) | [V] bundle version string, index.js |
| Build | Create React App (webpack 5) | `static/js/main.[hash].js`, asset-manifest, `REACT_APP_*` | [V] |
| Language | JavaScript (JSX), no TypeScript in app code | | [V] sources |
| Styling | SCSS per component + CSS custom properties; Bootstrap 4.3.1 CSS (CDN) | | [V] |
| Font | Inter (rsms.me) | | [V] |
| Routing | react-router-dom v5 + history | `Switch`, `Redirect` | [V] |
| State | React Context + component state | no Redux | [V] |
| UI primitives | Radix UI (dialog, dropdown-menu, select, checkbox, radio-group, popper, icons) | | [V] |
| Charts | @nivo/bar (+ d3-scale/shape, @react-spring/web); custom SVG for market graph | | [V] |
| Carousel | Swiper (react, navigation/pagination/scrollbar modules) | | [V] |
| i18n | i18next + react-i18next | en, de, es, fr, it, pt | [V] |
| Head mgmt | react-helmet-async | | [V] deps |
| Cookies | react-cookie / universal-cookie | | [V] |
| Utilities | lodash, lz-string, buffer, idb | | [V] |
| Consent | vanilla-cookieconsent v3 | | [V] |
| Client storage | IndexedDB (custom wrapper), localStorage, sessionStorage | | [V] |
| Auth | Firebase Auth (modular v10+/11, adapter for v8 API) | Google, Apple, email | [V] |
| Errors | Sentry (@sentry/react, browser) | consent-gated | [V] |
| Analytics | Google Analytics 4 (gtag), Amplitude Browser SDK 2 + autocapture/page-view/web-vitals/network-capture | consent-gated | [V] |
| CRM/push | Braze Web SDK (in-app messages, web push service worker 6.5) | marketing consent | [V] |
| Attribution | AppsFlyer PBA + OneLink, Meta pixel, FirstPromoter | marketing consent | [V] |
| Payments | Stripe Checkout + Billing Portal (server-created sessions) | | [V] source; Stripe itself [I] by function names |
| Mobile apps | React Native (shared `linemate-react-common`) | iOS id1635246793, Android com.linemate | [I] from shared-lib comments |
| Web server | Node.js Express (static + /api/chat BFF) on Google Cloud | | [I-strong] serve-static ETag, Express 204 |
| API | Spring Boot (Java/Kotlin) on Google Cloud (GFE) | | [I-strong] Spring error JSON, Security headers, CORS defaults |
| LLM | OpenAI (chat) | | [V] code comment; model [U] |
| Hosting | Google Cloud (App Engine / Cloud Run behind Google Front End, HTTP/3) | | [V] headers; product [U] |
| Data providers | Sportradar, Opta, Stats Perform, sportsbook & exchange feeds (Polymarket, Kalshi, Novig) | | [V] ids/fields |
| Affiliate tracking | gdcgroup.io links | | [V] |
