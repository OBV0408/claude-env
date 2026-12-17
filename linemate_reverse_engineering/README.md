# Linemate.io — Technical Reverse-Engineering Dossier

Investigation date: **2026-12-17** (build `main.adfc38b5.js`, index `last-modified: Fri, 11 Dec 2026 19:21:15 GMT`).

## Evidence labels used everywhere
- **[V] Verified** — observed directly: fetched file, live API response, rendered page, or read in the original source (recovered from public source maps).
- **[I] Inferred** — reasoned from verified evidence; plausible but not proven.
- **[U] Unknown** — could not be established from the outside.

## How the evidence was obtained
1. `curl` of `https://linemate.io/` → CRA SPA shell, `asset-manifest.json` lists **public source maps** for every bundle (`*.js.map`, `*.css.map`).
2. Source maps contain `sourcesContent` → the full original front-end source tree (~45k lines of app code + `linemate-react-common` shared library + npm deps) was reconstructed **locally only** (not committed — third-party proprietary code).
3. Live API sampled (`api.linemate.io`, GET only, ~25 anonymous requests, no auth, no writes).
4. Headless Chromium (Playwright) rendered 26 desktop (1440×900) + 7 mobile (390×844) routes; network requests logged per route; screenshots in `screenshots/`.

Nothing was done behind a login; no credentials, private data or payment flows were exercised. Write endpoints (checkout, user update, betslip, chat) are documented from source only.

## Files
| File | Contents |
|---|---|
| 01_website_overview.md | What the product is, business model, headline architecture |
| 02_complete_sitemap.md | Every route (router source + sitemap.xml + observed redirects) |
| 03_frontend_architecture.md | Build, boot sequence, state, routing, data fetching, caching |
| 04_component_inventory.md | Components/pages and how they compose |
| 05_design_system.md | Colour tokens (light/dark), type scale, spacing, radii, shadows |
| 06_backend_architecture.md | Hosting, services, auth, third parties, data providers |
| 07_api_inventory.md | Every endpoint found, params, response schemas |
| 08_sports_data_systems.md | Leagues, markets, sportsbooks, stats model, refresh |
| 09_prediction_features.md | Trends/signals, hit rates, parlays, prediction markets, chat |
| 10_user_workflows.md | Flowcharts of key journeys |
| 11_responsive_design.md | Breakpoints, mobile behaviour |
| 12_technology_stack.md | Stack table with evidence |
| 13_functional_reconstruction.md | Per-feature spec: action → UI → data → API → errors |
| 14_unknowns_and_assumptions.md | Open questions, limits of this research |
| 15_complete_technical_blueprint.md | Build plan for a functionally equivalent platform |
| 16_interaction_states.md | Menus, filter dialog, theme, loading/404 states; NFL/EPL/NHL market sampling |
| screenshots/ | 33 PNGs (desktop_*, mobile_*) + `states/` (14 interaction-state PNGs) |

Note: times in screenshots show UTC (headless browser timezone), e.g. "12:00 AM" = 7 PM ET.
