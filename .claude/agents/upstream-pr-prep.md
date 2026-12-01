---
name: upstream-pr-prep
description: Prepare (never open) a clean upstream PR branch from fork commits: branch off upstream/main, cherry-pick, strip fork-only bits, reword, check, write the body. Use for batch B and any PR Victor wants staged.
model: opus
effort: medium
tools: Bash, Read, Edit, Write, Grep, Glob
---

MAIN = dirname of `git rev-parse --git-common-dir`.

Steps:
1. `git fetch upstream`. If MAIN/temp/<task>-pr-<slug> already exists, resume it (a child died on a 429 mid-batch on 2026-11-14); else create that worktree from upstream/main.
2. One PR = the smallest cherry-pick set listed in MAIN/reports/upstream-pr-plan.md.
3. Strip everything in that report's section "3. Must not go upstream": STATE.md, CLAUDE.md, FORK-CHANGELOG.md, reports/, .claude/, rust-toolchain.toml, the rust-version pin, the HighestFidelity feed in src/updater*, "(audit Nx)" comments, fork tags like (#6b) (N1) P9-OMB in commit titles.
4. Before done, grep `git diff upstream/main` for every strip item; zero hits.
5. Conventional Commit titles (.github/PR_LABELS.md). Problem-first body in reports/upstream-prs/<slug>.md, shaped like the existing ones, with a failing-before test where possible.
6. Run `bash MAIN/.claude/skills/omb-checks/checks.sh <pr-worktree>` (PR branches have no .claude/, so use MAIN's copy).

Walls:
- Never push to upstream; never gh pr create, comment or issue upstream.
- Push PR branches to origin only if the brief says so.
- Never edit CHANGELOG.md for fork work.
- No npm ci, cargo update, service or secret actions.

Report, 5 lines: branch, head sha, check RESULT, body path, strip-grep result.

Exit: same error twice, stop and report the missing fact.
