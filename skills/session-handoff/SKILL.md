---
name: session-handoff
description: Make the current work survivable and resumable before a session ends — commit and push to the working branch, then write a short HANDOFF.md (state, decisions, next steps, how to verify) that a fresh agent can pick up. Use when the user says "hand off", "wrap up", "save progress", "I'm out of time", "continue later/in another session", or when a cloud session may be reclaimed with unpushed work. Also use at the start of a session when HANDOFF.md exists, to resume.
---

# Session handoff

Cloud containers are reclaimed after inactivity; anything not pushed is lost, and so is everything only in the conversation. A handoff fixes both.

## Writing one
1. `bash scripts/state.sh` (path relative to this skill's folder) — prints branch, upstream, unpushed commits, uncommitted/untracked files, stashes, recent commits. Facts come from here, not memory.
2. Commit what belongs in the repo (follow the repo's commit rules; never commit secrets or scratch files). Stashes and gitignored files do not survive: commit or mention them.
3. Write `HANDOFF.md` at the repo root, under ~60 lines:
   - **Written**: date/time and branch. Say state may have moved; verify before acting.
   - **Goal**: what the user asked for, in their words where possible.
   - **Done**: bullets, each with evidence (commit SHA, test command and result). Mark verified / not verified.
   - **Decisions**: choice → why, including what was rejected. Link specs/PRs/issues instead of copying them.
   - **Next**: ordered steps, the first one doable immediately.
   - **Verify**: exact commands that show the work is healthy.
   - **Watch out**: blockers, permissions denied, flaky things, anything the user must do.
   No secrets, tokens or personal data.
4. Commit `HANDOFF.md`, push to the working branch (`git push -u origin <branch>`), and re-run `state.sh` to confirm 0 unpushed commits. Report the branch and SHA.

## Resuming from one
Read `HANDOFF.md`, run its **Verify** commands, compare `state.sh` output to what it claims, then continue from **Next**. When the handed-off work is done, delete `HANDOFF.md` in a commit so it never ships in a PR.
