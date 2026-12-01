---
name: omb-checks
description: Offline fmt, cargo test, clippy (linux + windows-gnu) and node checks for the OpenMouse-Bridge fork; run before every merge or after a fix.
---

# omb-checks

When: before every `merge --no-ff` to main, and whenever a child says green (re-check it, never trust the claim).

How: `bash .claude/skills/omb-checks/checks.sh <worktree> [out] [--fast]`, or spawn the `bridge-checker` agent. `--fast` skips both clippys. Out defaults to `<main>/temp/omb-checks-<YYYYMMDD-HHMM>.out`; target dir to `<main>/temp/omb-target` (override with CARGO_TARGET_DIR). Last line is `RESULT: PASS | FAIL <steps> | INCOMPLETE <steps>`; exit 0 only on PASS.

Known baselines (main): cargo test 342 + 53 + 11 pass; native-hid 54/54 with deps installed; .github/scripts node tests all pass.

Known walls:
- Box main checkout has no native-hid/node_modules, so `INCOMPLETE native-hid` is expected there. Never npm ci without Victor's OK.
- A cold target build takes minutes; reuse a warm CARGO_TARGET_DIR.
- GTK dev libs are absent on the box, so old parents (27c21b7^) may not build.
