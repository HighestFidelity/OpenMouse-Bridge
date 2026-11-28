# Advisor: after upstream merged #106-#109 (2026-11-13)

Fable 5.2, read-only. Checked ~02:00 UTC against upstream/main 86974b1 (fetched, 12 commits past ee9b799) and fork main 6c52e5e.
GitHub API reached without a token (public REST). Cherry-picks and the sync were simulated in a throwaway clone; nothing was
built or tested [Unverified: compile and tests of every branch below]. Fork Actions and secrets state not readable without a token.
This is also the pending Fable 5.2 review of reports/upstream-pr-plan.md, items 5-14 only.

## Ranked recommendations
1. Send wave 2 in 3 batches, not 10 at once. Why: 4 at a time got merged 4/4 in 22 minutes with zero comments, and CodeRabbit is rate-limited there, so the maintainer reads each PR by hand.
2. Batch A tonight: items 5, 6, 11, 13. Why: all four cherry-pick clean onto 86974b1 and are in build 2, which passed Victor's Windows test.
3. Hold the CI PRs (7, 8, 9) until upstream's first weekly release run is green. Why: weekly-release.yml fires for the first time today, Fri 20:00 UTC, and all three need a hand re-apply anyway.
4. Batch C next week: 12, then 14, then 10 alone and last. Why: merged now means shipped to every user within 7 days (auto-update is on by default), and 10 and 12 never ran on real hardware.
5. Write fix/feat/perf PR titles as end-user sentences. Why: weekly-release.mjs pastes the title into CHANGELOG.md and the in-app "What's new" verbatim.
6. Sync fork main with a real merge of upstream/main on t3/sync-upstream, after the 1.0.1 release commit lands. Why: no force-push, no hash churn, and the merge base moves so the next sync is small.
7. No fork release, no v* tag on origin. Why: fork release.yml refuses without signing secrets, and any fork release becomes the update feed of Victor's installed build (src/updater.rs:25).
8. Leave install-linux.sh on upstream. Why: origin has 0 tags, so pointing it at the fork gives a 404; the script is byte-identical to upstream's since #107.
9. Keep the "Generated with Claude Code" line, skip a thanks comment. Why: merged 4/4 with it and upstream's own log has 23 Claude co-author trailers; a comment needs Victor's word and is 4 notifications of nothing. One thanks line in the first batch A body does it.
10. One pop-up for Victor: delete the 4 merged PR branches (local + origin), and a 2 minute Hybrid mode test on his build2 exe. Why: deletes need his yes; the test turns item 12's "not run on hardware" into evidence.

## 1. Wave 2
Upstream since ee9b799: our 4, #60 Iris, #62 Scyrox, #110 #111 #112 panel and tray, #101 Wayland notifications, #114 protocol v0.59.0,
#115 changelog grouping. None of them implements items 5-14.
Maintainer signals: 9 outside PRs merged in one sitting (22:52 to 23:24Z); own #105 closed ("keeping the PR flow for keyboard
protocol updates"), so protocol auto-merge stays fork-only; active tonight (#100 rebase notes, 01:34Z). The plan's "expect rewrites" was too gloomy.

| Item | Onto 86974b1 | Batch | Note |
|---|---|---|---|
| 5 remote-image IPv6 (28d2cf1) | clean | A | title is jargon, reword |
| 6 native-hid checkout path (0d642f5) | clean | A | gates only the dev fallback, bundled paths untouched |
| 11 first-scan batteries (997d64d) | clean | A | "Refs #79", never "Fixes": #79 is open and its Redragon half is not in this |
| 13 catalog save (9174b33) | clean | A | |
| 7 CI secrets (164c7d3 + e91f3cb half) | conflict: ci.yml, gpui-build.yml, release.yml | B, first | hand re-apply. Upstream ci.yml already has contents: read and persist-credentials: false, skip those. Left: release.yml contents: write for every job, signing secrets in job-level env, inline github.ref_name. Cover the 2 new workflows too |
| 8 SHA pins, Node hashes | conflict (same commit) | B, after 7 merges | 56 of 58 `uses:` are unpinned now, incl. the new files. #98 landed, so drop the appimagetool hunk |
| 9 pre-release tags (3ee7f5a half) | conflict: release.yml | B, after 7 | worth less now: releases are cut by automation as plain x.y.z [Inference]. First to drop on pushback |
| 12 Hybrid monitor (ec7efa7) | 1 hunk, service.rs refresh_game_catalog: keep upstream side | C | as planned, after Victor's 2 minute test |
| 14 rm bridge-server.mjs (b5f1bf6) | cherry-pick conflicts; a plain `git rm` is clean | C | #62 edited 1 line of it yesterday; nothing references it; say both in the body |
| 10 peer-uid (6c8c082 + 6c51951) | clean as a stack | C, last, alone | fail-closed, Linux only. Same-uid path has a real-socket test; cross-uid refusal and Flatpak/Snap browsers never ran [Unverified] |

- Merge none, split none, drop none. Each batch A branch needs its own check run before opening (the plan only built stacks).
- Titles: upstream's 1.0.1 notes will show ours as "Bound what PUT /v1/battery can make Bridge hold." and "Trust the Vite dev origins
  only in debug builds." (generated with their script). Only linux/macos/windows scopes show, as a prefix. Suggested shape:
  `fix(linux): only the account running Bridge can use its local API`. ci and chore titles are hidden.
- CI evidence: dispatch gpui-build.yml on the fork branch of PR 7 (Actions is on) so the body can say green on a runner, unsigned path.
  release.yml cannot be dry-run without a tag: do not try.
- Plan verdicts gone stale: "CI on main pushes (a73f057) fork-only" is moot, #103 runs CI on main again. "One Node pin source
  (4921da8)" is pitchable with 8: upstream keeps NATIVE_HID_NODE_VERSION in 3 workflows with a "Keep in sync" comment.
- Open upstream (API): issues #21 #31 #74 #79, PRs #58 #61 #100 #113. Wave 2 overlap: only #79. #58 G-Wolves is the last open
  device PR and clashes with merged #62 [Inference]; still do not duplicate it. #61 overlaps only the HOLD hid-reads stack.
- Branch names: local `upstream/<topic>` sits in the same namespace as remote-tracking `upstream/main`. Use `pr/<topic>`.

## 2. Sync
Merge, not rebase or reset-and-replay. Fork is 89 ahead, 16 behind, built from --no-ff topic merges. A rebase or replay rewrites all
89, needs the force-push the guardrail blocks, and breaks every hash cited in STATE, FORK-CHANGELOG, the audit and E-Daddy's clone.
Revisit a patch-stack rebuild only once waves 2 and 3 shrink the delta.
Simulated `git merge upstream/main` into 6c52e5e: 13 conflicted files, 21 hunks + 1 modify/delete.
- ci.yml (6 hunks): do not resolve by hunk. Take upstream's file, re-apply fork policy as one commit: SHA pins, Rust 1.99.1
  (rust-toolchain.test.mjs fails until done), native-hid-node.mjs, no protocol-only shortcut.
- gpui-build.yml, release.yml (1 each): appimagetool. Take upstream's `gh release download` loop (same SHA-256 both sides); check the step keeps `env: GH_TOKEN`.
- src/hid.rs (2): keep the fork helper undeclared_feature_buffer_len (same 3 vendors as upstream's inline arms); take upstream's comment (drops "(audit N12)").
- src/hid_access.rs (1): take upstream's test name. src/drivers/mod.rs (3): keep the fork Redragon bits beside upstream's #62 rewrite.
- native-hid apply.mjs, button-listener.mjs, brands.mjs, README.md, candidate-devices.test.mjs (add/add): upstream's merged #62 wins
  (it imports SCYROX_PRODUCT_IDS from protocol v0.59.0), then re-fit the fork's G-Wolves classesFor() on top.
- native-hid/package.json: upstream deps (mouse v0.59.0, keyboard v1.6.1), fork's trimmed allowScripts moved to the new tags. bridge-server.mjs stays deleted.
Checked clean: the 4 duplicated fixes auto-merge with no doubled fn/const names in api.rs, config.rs, service.rs, hid.rs,
hid_access.rs, games.rs, panel.rs, drivers/mod.rs. src/updater* is untouched upstream, so the fork feed survives by itself.
A simulated `chore(release): 1.0.1` bump merges clean too (Cargo.toml keeps rust-version).
Arrives silently, needs a decision: update-keyboard-protocol.yml (auto-merge, the thing 762c2ea removed for mice) and
weekly-release.yml (Friday cron, pushes a bump commit and tag to main). Both exit at the PROTOCOL_UPDATE_TOKEN check on the fork
[Unverified: secret absent, schedule state]. Cheapest: disable both in the fork's Actions tab, no file divergence (Victor's call).
Accept when: temp/omb-checks.sh is green, `git diff upstream/main --stat` shows only fork-only deltas, updater.rs:25 still says
HighestFidelity. Then a 3rd E-Daddy build, and Victor clicks the tray icon twice: #112's hide and show meets the fork's
repaint-only-on-change (4822aa6) [Inference: possible stale panel].

## 3. Rest and risks
- Upstream 1.0.1 (today 20:00 UTC, first run of that workflow [Unverified it succeeds]) carries all 4 fixes. Nothing to do.
- Issues: nothing to close. None of the 4 PRs maps to an issue, and we have no rights there anyway.
- Wave-1 commits carry no Co-Authored-By trailer although plan line 144 says keep it. Pick one for wave 2; upstream does not mind either.
- Authorization: wave 2 PRs ride on Victor's "after the maintainers respond" (per the brief; ledger 2026-11-12 02:27 PT).
  Comments, the issue-first ask for update signing (item 20) and branch deletes do not.
- Risks, ranked: (1) weekly auto-release plus auto-update ships anything of ours within 7 days; (2) CI PRs unproven on a runner;
  (3) a PR flood burns the goodwill 4/4 just bought; (4) upstream's scheduled workflows landing on a fork with Actions on.
Scratch: /tmp/omb-adv-clone, /tmp/omb-adv-api (mine, safe to delete).
