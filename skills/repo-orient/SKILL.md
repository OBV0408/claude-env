---
name: repo-orient
description: Build a compact mental map of an unfamiliar or large codebase without reading it wholesale — languages, entry points, build/test commands, layout, and git hotspots. Use when starting work in a repo you haven't seen this session, when asked "how is this project structured", "where does X live", "onboard me to this repo", or before planning a multi-file change.
---

# Repo orientation

Goal: understand the project in ~2–4k tokens, then read only what the task needs.

## Steps
1. Run `bash scripts/orient.sh [repo-path]` (path relative to this skill's folder). It prints a bounded summary: tracked-file counts by extension, top-level tree, manifests, likely entry points, test/CI config, README headings, and the most-changed files in recent history. It never prints file bodies.
2. Read in this order, stopping when you have enough:
   - `CLAUDE.md` / `AGENTS.md` / `CONTRIBUTING.md` if present (project conventions win over defaults).
   - The manifest(s) it found (scripts section only, e.g. `jq .scripts package.json`).
   - CI workflow `run:` steps — these are the real build/test commands.
3. For code: use Serena (`s.lsp.get_symbols_overview(path)`, `s.lsp.find_symbol(name_path, include_body=True)`) or `rg -n` to locate symbols; read bodies only for what you'll change.
4. Write a 5–10 line map in your reply (purpose, layout, how to build/test, where the task's code lives). Don't paste the script output back.

## Notes
- Git hotspots (files changed most often) are where bugs and active work concentrate — good first reads for debugging.
- For monorepos, run the script once at root, then again on the relevant package.
- If the repo lacks a CLAUDE.md and you'll work here repeatedly, offer to create a short one (the `claude-md-management` plugin helps).
