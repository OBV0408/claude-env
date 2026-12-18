# Skills and subagents survey — 2026-12-15

Scope: what to add to this setup beyond what it has (see README "Architecture"). Labels: **verified** = ran it or read the source; **reported** = secondary source; **inferred**.

## Rules that decide cost and quality
- **Descriptions are the always-on cost.** Every installed skill's description is in context every session; bodies load on use. Measured with `repo-health.sh` (verified): trailofbits/skills 100 skills ≈ 9.2k tokens, getsentry/skills 32 ≈ 2.4k, mattpocock/skills 39 ≈ 1.4k. Cherry-pick, don't install packs.
- **Anthropic authoring guidance** ([best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices), reported via researcher): body < 500 lines, references one level deep, third-person "what + when" description ≤ 1024 chars, name ≤ 64 lowercase-hyphen, scripts for deterministic steps, test on several model sizes. `tests/test-frontmatter.sh` enforces the mechanical parts.
- **Unknown frontmatter fields are silently ignored** ([sub-agents docs](https://code.claude.com/docs/en/sub-agents), verified; field names also found in the CLI binary). A typo like `tols:` gives an agent every tool. Hence the lint.
- **Subagents cost tokens; delegate only read-heavy work that compresses.** Anthropic's [multi-agent post](https://www.anthropic.com/engineering/multi-agent-research-system): agents ≈ 4× chat tokens, multi-agent ≈ 15×; poor fit for tightly coupled coding work. Rule used here: delegate when output is verbose and the answer is short (tests, logs, broad research).
- **Read-only agents: allowlist `tools`, leave out Bash** unless needed; `disallowedTools` is weaker because later tools are inherited (docs, verified).

## Experiments run this session
| Experiment | Result |
|---|---|
| `test-runner` agent, headless, default permissions | Blocked: pipes/redirects and `/tmp` paths need approval. Agent correctly refused to bypass. **Fix:** run plain commands. |
| Same, scoped `--allowedTools` | Pass path: 3/3 CI steps, 2 turns, ~$0.04. |
| Planted bad agent file | First run blocked: agent rewrote the command to an absolute path, which didn't match the allow rule (rules match literal text). After telling it to run commands verbatim: both errors reported with `file:line`, ~$0.04. |
| Auto-delegation: "run the tests" with `test-runner` installed | 0/2 prompts delegated (Claude ran the small suite inline, which is cheaper here). With "Use proactively" in the description: 1/2. Auto-routing is unreliable; ask for it by name ("use test-runner") on big suites. |
| `session-handoff` trigger test (3 positive, 1 negative) | 4/4 correct. |
| `install.sh` test harness | Found a real bug: `--copy` re-runs never refreshed their own copies. Fixed. |
| Sentry `gha-security-review` checklist, applied by reading to `check.yml` | Clean (push/pull_request only, `contents: read`, no secrets, no untrusted expressions, first-party action on tag). |
| Sentry `skill-scanner` run on installed skills | Not run: the session's safety classifier blocked executing a downloaded script against installed plugins. Script read: static, stdlib + pyyaml, no network. Run it yourself if wanted. |

## Candidates — ranked
| Skill | Source / license | Desc. cost | Why / why not |
|---|---|---|---|
| `skill-scanner` ✅ vendored | getsentry/skills, Apache-2.0 | ~18t | Static security scan of a skill dir before installing it; complements `tool-evaluation`. Best next add. |
| `gha-security-review` ✅ vendored | getsentry/skills, Apache-2.0 | ~91t | Workflow exploitation checklist (pwn-request, expression injection, pinning). Useful whenever a repo gets Actions. |
| `supply-chain-risk-auditor` | trailofbits/skills, CC-BY-SA-4.0 | ~91t | Dependency risk (advisories, abandoned deps). Fills the "dependency" gap. Share-alike license: install as plugin, don't vendor. |
| `agentic-actions-auditor` | trailofbits/skills, CC-BY-SA-4.0 | ~142t | Audits Claude Code Action / AI-agent workflows specifically. Only if you add `claude.yml` to repos. |
| `iterate-pr` | getsentry/skills | ~53t | Loop until CI green and review addressed. Overlaps `github-ops` + PR autofix subscriptions; skip. |
| `handoff` | mattpocock/skills, MIT | ~21t | Writes to `/tmp` — lost in cloud containers. Replaced by our `session-handoff`. |
| trailofbits `gh-cli` | CC-BY-SA-4.0 | ~43t | Has hooks that steer to `gh`; this setup already does that via `github-ops`. Skip. |

Gaps still open (no good existing skill found, reported): release/changelog automation, durable decision memory (ADRs), graded-evidence research ledger.

## Agents
Added `test-runner` (haiku). Considered and skipped: code-reviewer (built-in `/code-review` covers it), security-auditor (`/security-review`), language-persona agents (a skill or CLAUDE.md does it cheaper), docs-writer (marginal).
