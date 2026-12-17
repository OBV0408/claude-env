# 14 — Unknowns, Assumptions, Limits

## Research record
| What | Method | Result |
|---|---|---|
| HTML, robots, sitemap, manifest, asset-manifest | curl | V |
| JS/CSS bundles + source maps | curl → extracted `sourcesContent` locally | V full source (app + shared lib) |
| API responses | ~25 anonymous GETs (configuration, location, games, teams, trends, parlays, hitRates, prediction, players, search, roster, injuries, markets) | V |
| CORS/error behaviour | OPTIONS + bad ids + unauthenticated `/users/v1/current` | V |
| Rendering & network | Playwright, 26 desktop + 7 mobile routes | V; screenshots saved |
| Logged-in / premium UI | not accessed (no account; would require credentials) | **U** |
| Write endpoints (betslip, checkout, chat, imageAnalysis, user update) | source only, not called | V-src only |

## Unknown [U]
1. Backend language specifics (Java vs Kotlin), database, queue, job scheduler, cache layer.
2. Exact Google Cloud product (App Engine vs Cloud Run vs GKE).
3. Trend generation rules: how the window N is chosen, qualification thresholds, ranking score, dedupe of near-identical trends.
4. Parlay construction algorithm (leg selection, correlation handling).
5. `winPercentage` formula; `matchupGrades` thresholds; "Good Form"/"Matchup Owner" tag rules.
6. Odds ingestion source(s) and refresh cadence; how `opening` is populated.
7. Prediction-market `marketSplit` exact definition and movement window.
8. "Most bet on" / "Most searched" data source (Linemate user activity vs operator data).
9. Server-side enforcement of premium on trend/parlay/tool data for free tokens (only client gating verified; anonymous discovery endpoints return `[]`).
10. Chat: model, system prompt, tool schema, rate limits.
11. Image analysis engine (OCR/vision vendor).
12. Premium-only UI states (With/Without filters, advanced tools pages, Socials, playbook features) — seen in code, not rendered.
13. Mobile app parity details.

## Assumptions made
- "Spring Boot" from default error JSON + Spring Security headers + CORS defaults (strong but not proven).
- "Express" for linemate.io from serve-static ETag format and 204 preflight behaviour.
- Radix Colors palette origin (exact value match).
- `gdcgroup.io` = affiliate network tracking domain (owner not verified).
- Trend `id` = SHA-256 of trend identity (64 hex chars; hash input unknown).

## Contradictions resolved
- `sitemap.xml` lists `/{league}/props`, `/home`, `/leaderboard`; the router uses `/{league}/tools/props`, `/{league}/tools/stats` → sitemap is stale; those URLs render NotFound.
- Pricing "US$149.99" with "US$59.99/year": the 149.99 is the struck-through reference price (`discountPercentage` logic in Pricing.jsx); 59.99 is charged.
- `/bonuses` and `/picks` exist in nav code but redirect to `/`.
- `/api/status/v1` is called by `fetchServerStatus` but returns 404 → feature unused/retired.
- Tool routes in screenshots show the home page because the anonymous session was redirected (expected behaviour, not a bug).

## Observed defects (incidental)
- Requests to `/v3/teams/undefined/injuries` on player and team profile pages.
- Source maps publicly served (exposes full front-end source).
- Times rendered in browser timezone (UTC in headless) — correct behaviour, noted for screenshots.

## Ethics / scope
Only public, unauthenticated, read-only access; low request volume; no bypass of paywalls; client keys present in the bundle are intentionally not reproduced. Third-party source and data were not committed to this repository.

## Terms of Use (verified 2026-12-17)

linemate.io/terms prohibits access "through automated or non-human means, whether through a bot, script", "data mining, robots, or similar data gathering and extraction tools", scrapers/offline readers, and reverse engineering of the Site's software (except as permitted by applicable law); content is licensed for personal, non-commercial use, and use "as part of any effort to compete with us" is prohibited. This dossier was produced with scripted, read-only, low-volume access to public pages and anonymous endpoints. Anyone using it should treat it as research documentation, not as permission to scrape Linemate or to clone its content, and should get legal advice before building a competing product from it. Its data must not be ingested by other projects (see `OBV0408/patrick` `reports/research/linemate-learnings-2026-12-17.md`).
