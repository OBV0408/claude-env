# Patrick — NBA player-prop intelligence system (v1 design)

Status: draft for approval (rev 2: $0 budget) · 2026-12-14 · Author: Claude, with the user

## 1. Intent

Patrick is a statistical system that learns how and why individual players' stat lines vary
(matchup, teammates/availability, minutes and workload, rest and schedule, role), and turns that
into **pre-game probabilities for player stat props**. The user will use it for:

1. **Research and experimentation (v1's purpose):** build a working predictor of **individual stat lines**
   and prove, over time and on evidence, whether it is any good, **before any money touches a market**.
   Markets (DraftKings, Kalshi, PrizePicks, …) are seen as biased; Patrick's job is to be the real predictor,
   with markets used only as a free comparison where available.
2. **Learning / class discussion:** the user is a CS major doing this as self-directed research for open
   discussion in a stats class; nothing is graded or due. Python throughout.

**Budget: $0** until results are verified over time.

The user's full "Patrick – Refined Master System Prompt" (copied verbatim to `2026-12-14-patrick-charter.md` next to this file; it moves to the Patrick repo as `docs/charter.md`) is the governing charter. This document
says what v1 builds from it. The charter's non-negotiables apply throughout: no fabrication, no
look-ahead leakage, no silent overwrites, document limitations, and adopt methods only after
they beat baselines.

## 2. Goals (v1)

- **NBA only.** Other leagues come only after the v1 loop works (see §10).
- For **every rotation player in every game** (not only players with a posted prop), archive **before tip-off**
  a full predictive distribution for each v1 stat (stored as quantiles plus distribution parameters), with the
  model version and the feature snapshot. From it, P(over) for any line is derivable.
- Where free market lines exist, snapshot them (with timestamps) and also archive P(over) at those lines.
- After games: grade every archived prediction against the official box score. Primary metrics are **proper
  scoring rules on actual outcomes** (CRPS/log score, calibration); market comparison is secondary and only
  where free lines were captured.
- A daily report (written by the Patrick agent) covering prediction performance, large misses and
  their likely causes (with evidence), and any newly supported relationships.
- Stat categories (v1): **points, rebounds, assists, made threes, and PRA (points + rebounds + assists)**.
  Others (steals, blocks, turnovers, double-doubles) come later.

## 3. Non-goals (v1)

- NFL, NHL and MLB. The schema keeps a `league` column so adding them later doesn't need a redesign.
- Placing bets or entries, or any account integration with a sportsbook or DFS site.
- Any paid data source or service (v1 budget is $0).
- PrizePicks lines (dropped by the user: not important for v1; also no free legitimate source).
- DFS lineup optimization and overall fantasy-point projections.
- Live and in-game projections.
- A hosted database or web dashboard (see Approach C in §5).

## 4. Anti-goals (failure even if it "works")

- Any number in a prediction or report that the pipeline did not compute from stored data.
- A prediction whose inputs include information published after its `predicted_at` timestamp
  (leakage), or a prediction stored after game start.
- Editing or deleting an archived prediction or line snapshot. Corrections are new, versioned rows.
- Collecting lines by scraping sites whose terms forbid it (DraftKings, PrizePicks directly).
- Claiming an edge or profit without out-of-sample evidence against the market baseline.

## 5. Approaches considered

| | Approach | Trade-off | Decision |
|---|---|---|---|
| **A** | **Deterministic Python pipeline on a GitHub Actions timer in a new private repo. Append-only files + DuckDB. The Patrick Claude agent handles analysis and reports.** | Cheap and runs on time, which matters most for recording lines before lock. Reproducible for coursework. Needs API keys as Actions secrets. stats.nba.com may block GitHub's servers (inferred). | **Chosen** |
| B | A scheduled Claude cloud session runs everything daily | Simplest to set up, but costs a full Claude session per day, has start-time jitter before lock, and is harder to debug | Rejected |
| C | Hosted Postgres/Supabase + an external scheduler | The charter's "ideal architecture" built up front. Overkill before the loop proves itself, and adds an account and credentials to manage | Deferred until it's needed |

**Key principle (agreed):** probabilities come from versioned code, never from the LLM's judgment. Claude
(Patrick) runs and inspects the loop, investigates deviations, proposes features and writes findings.

## 6. Environment facts and constraints

- **Verified 2026-12-14:** this Claude cloud environment's network policy blocks stats.nba.com,
  cdn.nba.com, site.api.espn.com, api.elections.kalshi.com, api.the-odds-api.com and
  basketball-reference.com. Only package registries are reachable. Running or testing ingestion
  from Claude cloud sessions needs these hosts allowed (an environment change the user approves).
  GitHub Actions has open egress, but NBA's stats site is widely reported to block cloud IPs
  (**inferred**; verify early, see §7).
- Containers are ephemeral. The only durable state is the git repo (and any external services).
- All timestamps are stored in UTC. Game dates also keep the local (ET) date as a separate field.
- Secrets live only in GitHub Actions secrets or a local `.env` (gitignored), never in the repo.

## 7. Data sources (to verify in the first build step)

| Need | Primary | Fallback | Status |
|---|---|---|---|
| Schedule, box scores, player game logs | `nba_api` (stats.nba.com) | NBA live-data CDN boxscore JSON (`cdn.nba.com/static/json/liveData/...`) | Inferred working. Verify from Actions on day 1 |
| Historical game logs for backtests (2-3 seasons) | `nba_api` bulk game logs, run once locally or from Actions | Basketball-Reference (rate-limited; check its terms first) | Inferred |
| Injury and availability | NBA official injury report (published as PDF several times per day) | Odds API player availability is not available. Use starting lineups from the boxscore after the fact | Inferred. Parsing the PDF is a v1 stretch goal |
| Sportsbook player props (DraftKings and others) | The Odds API **free tier only**, if one exists, used sparingly (e.g. one pre-game snapshot of a few markets on selected nights) to stay inside its allowance | None; Patrick runs fine without lines | Free-tier existence and size **unverified**; probe checks it |
| Kalshi | Official public Kalshi API (read-only market data) | none | API **verified to exist**. Whether NBA player-prop markets exist and are liquid is **unverified** |

The first implementation task is a **source probe**: a script, run from GitHub Actions, that hits each
source once and records what it returns. Later plan steps adjust to those results.

## 8. Architecture

### 8.1 Repo layout (new private repo, e.g. `patrick`)

```
patrick/
  .claude/agents/patrick.md      # the Patrick agent: charter + v1 operating instructions
  .claude/skills/patrick-daily/  # daily-report procedure (read metrics, investigate misses, write report)
  src/patrick/
    sources/   nba_stats.py  odds_api.py  kalshi.py      # thin clients; each returns raw + parsed
    ingest/    results.py  lines.py  schedule.py
    features/  build.py                                   # point-in-time features only
    models/    baseline_market.py  baseline_rate.py  v1_minutes_rate.py
    predict.py  grade.py  report_data.py
    store.py                                              # append-only writers + DuckDB views
  data/
    raw/<source>/<YYYY-MM-DD>/<retrieved_at>.json.gz     # immutable raw archive
    tables/<table>/<YYYY-MM-DD>/<run_id>.parquet         # append-only: new file per run, never rewritten
  reports/<YYYY-MM-DD>.md                                 # daily reports (agent-written)
  findings/findings.jsonl                                 # intelligence layer, append-only
  .github/workflows/{results,lines,predict,grade}.yml
  docs/methodology.md                                     # living methodology and provenance notes
```

### 8.2 Data model (maps to the charter's layers)

Every row carries `source`, `retrieved_at` (UTC), `published_at` (UTC, when the source gives it), `league`.

- **Core entities:** `players`, `teams`, `games` (id, start_time_utc, home/away, status), `player_team_stints`.
- **Statistical records:** `player_game_stats` (minutes, pts, reb, ast, fg3m, fga, fta, usage inputs, …), `team_game_stats`.
- **Context:** `availability` (player, game, status, report_time), `starting_lineups`, `rest_schedule`
  (days of rest, back-to-back, travel; derived), later `coaching`.
- **Market:** `line_snapshots` (game, player, market, stat, line, over_price, under_price, book, snapshot_at).
  Append-only, and many snapshots per prop are expected.
- **Intelligence:** `findings.jsonl` records with `kind` ∈ {observation, hypothesis, finding},
  `status` ∈ {open, supported, rejected}, evidence query or notebook reference, created_at, supersedes.
- **Predictions & evaluation:** `predictions` (prediction_id, game, player, stat, line, book, p_over, model_version,
  feature_snapshot_hash, predicted_at), `outcomes` (actual value, graded_at), `model_versions` (code git SHA,
  params, training window), `metrics_daily`.
- **System:** `job_runs` (job, started_at, finished_at, status, rows_written, error), `sources` registry.

Storage choice (my call): append-only Parquet, one new small file per job run (never rewriting an existing file, so git stores each byte once), committed to git; a periodic compaction job may write consolidated copies under a new path but never deletes originals. DuckDB reads them
directly, and `store.py` exposes views. Rationale: diffable, free, durable via git, and easy for coursework
(pandas/R can read Parquet). Re-evaluate if the repo grows past ~1 GB.

### 8.3 Daily cycle (GitHub Actions, all times ET; cron is in UTC)

| Job | When | Does |
|---|---|---|
| `results` | ~06:00 | Ingest last night's final box scores and update player/team tables |
| `grade` | after `results` | Grade every prediction for completed games. Write `outcomes` and `metrics_daily` |
| `lines` | ~10:00, ~15:00, then every 30 min from 90 min before each tip until tip | Snapshot props from each source. The last pre-tip snapshot approximates the closing line |
| `predict` | after each `lines` run | For props with a fresh snapshot and a game not yet started: compute p_over with the current production model and the baselines, then append rows |
| `commit` | end of each job | Commit data changes. The commit time is independent evidence that the prediction came before tip |
| Patrick report | on demand, or as a Claude scheduled task in the morning | Read metrics and misses, investigate, write `reports/<date>.md`, append findings |

**Leakage guards (code, not policy):** `predict` refuses any game whose `start_time_utc <= now`. Features are
built only from rows with `retrieved_at < predicted_at` (and `published_at` when known). `grade` checks
`predicted_at < start_time_utc` and flags violations instead of scoring them.

**Lines are optional input.** `predict` runs for every scheduled game ~90 min and ~30 min before tip (re-run
when availability changes) whether or not lines exist. Kalshi snapshots follow the same times (free). Odds API
snapshots, if a free tier exists, are rationed to its allowance by a hard credit counter in code.

### 8.4 Models

All models output P(stat > line) for any line, through a full predictive distribution for the stat.

- **Baseline M (market, opportunistic):** de-vigged implied probability (sportsbooks) or contract mid (Kalshi),
  only where a free line was captured. Reported as a comparison, not a gate.
- **Baseline R (naive rate):** the player's last-N-games and season mean, with a fitted count distribution
  (negative binomial for reb/ast/3PM; normal or NB for pts and PRA; the plan decides from the backtest).
- **v1 (minutes × rate):** projected minutes (recent minutes, rest, teammate availability, blowout risk from the
  spread) × per-minute rates adjusted for opponent pace and defense, then the same distributional layer.
- **Promotion rule:** a model becomes "production" only after it beats Baseline R on proper scoring rules (CRPS
  and calibration) in a point-in-time backtest **and** over ≥ 4 weeks of live, pre-registered predictions. Market
  comparison is reported alongside where available. Every model keeps running in shadow, so all are archived.
- **"Verified over time" (the gate before any money):** documented in `docs/methodology.md` before live
  predictions start, so the bar can't move after seeing results: at minimum, live out-of-sample calibration
  within tolerance and a statistically significant improvement over Baseline R, plus a positive result against
  captured market lines on a pre-stated minimum sample. Patrick reports progress toward this gate; it never
  declares it passed without the numbers.

### 8.5 Evaluation

Primary (all predictions): CRPS and log score on actual values; PIT histograms / quantile coverage
(calibration); MAE of the median; all by stat and model. Secondary (where free lines were captured): log loss
and Brier at the line versus the market's implied probability, hit rate by confidence bucket, and a clearly
labeled *hypothetical* flat-stake ROI. All metrics are computed from the archive by code.
The report quotes them, and never recomputes or estimates them.

Backtest: point-in-time, stats-only backtest (Baseline R vs v1 on realized outcomes) over 2-3 past seasons.
No historical market lines (paid; out of scope). **Build order (my call):** historical dataset and backtest
first, since they give evidence in days rather than weeks, then the live loop.

### 8.6 The Patrick agent

`.claude/agents/patrick.md` holds the user's charter, adapted with v1 specifics: where the data lives, which
commands to run, the reporting template, and the rule that every number cited comes from a query or script
output that the report references. Tools: Read, Grep, Glob, Bash (to run DuckDB queries and the repo's
scripts), Write (reports/findings only). The "per-league research perspectives" from the charter come later:
the main session can dispatch one subagent per league, because subagents cannot start their own subagents.

## 9. What the user decided

- Purpose: v1 is research and experimentation to build a working predictor before money is involved.
  Individual stats over fantasy points. Class use is open discussion only; nothing is turned in.
- Budget: $0 until results are verified over time. Python.
- Markets are biased; Patrick should be the predictor. PrizePicks is not important.
- NBA first.
- Approach A.

## 10. Later (not v1)

NHL next (free official API; thinner prop markets), then MLB in spring, then NFL. Injury-report PDF parsing if
it isn't done in v1. A coaching/system layer. A hosted DB (Approach C) if the repo-as-database stops fitting.
A small notebook set for coursework.

## 11. Left to the builder

Exact cron times, library choices (httpx vs requests, pandas vs polars), feature engineering details within v1's
scope, Parquet partitioning details, report template wording, and test strategy (fixtures from recorded raw
responses; no live calls in tests).

## 12. Calls made after the builder check (my calls, correctable)

- **Prediction grain:** one prediction row per (prop, book, line) seen in a snapshot, because books post different lines. Headline metrics use a **reference line** per prop: the consensus (median) of sportsbook lines at that snapshot; per-book breakdowns are secondary. The ≥300-prop promotion threshold counts distinct (player, game, stat) props, not book rows.
- **Kalshi:** stored as binary contracts (yes bid/ask, last price, volume); implied probability = mid; flagged illiquid below a volume threshold the builder sets.
- **If NBA sources block GitHub Actions**, ordered fallback: (1) NBA CDN boxscore JSON, (2) a self-hosted Actions runner on the user's own computer, (3) a different free source (paid ones are out of scope for v1). The plan includes the day-1 probe and stops for a user decision only if (1) and (2) both fail.
- **Actions minutes:** estimated ~15-25 short runs per game day ≈ 400-700 min/month, inside the free private-repo allowance (2,000 min). **Inferred**; the plan adds a runtime log so it can be checked after week 1.

## 13. Open questions

None outstanding for the user. To verify during build: Kalshi NBA player-prop markets (existence/liquidity),
Odds API free tier, and NBA source reachability from GitHub Actions.
