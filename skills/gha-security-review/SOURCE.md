# Source

Vendored from https://github.com/getsentry/skills/tree/c6bfe453920f579a497019f3b03e8adbf182c32d/skills/gha-security-review
(Apache-2.0, see LICENSE).

**Local modification (2026-12-15):** `allowed-tools` narrowed to `Read Grep Glob`. Upstream pre-approves Bash (and Task) while the skill is active, but this skill reads untrusted content, so injected text could run shell commands without a prompt. Bash still works; it just asks under the session's normal permissions.

Update by re-copying from a newer commit, re-applying the modification above, and re-running the tests.
