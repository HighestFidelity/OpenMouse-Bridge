# Bug-to-test trial (P9-454, 2026-11-29)

Source: `git log -i --grep=fix --no-merges` on main e2e49bf = 112 commits (the 18 matching merges only wrap these).
Each diff was read (3 read-only miners, one per third, then re-triaged by the coordinator against tests on main).
Branch t3/bug-tests: tests only, no src logic touched. Proof logs: temp/P9-454-proofs/ (box, gitignored).

## Counts

| fixes mined | testable offline | already covered by a test | new tests written | proven real |
|---|---|---|---|---|
| 112 | 68 | 64 | 4 | 4 of 4 |

- Not testable offline: 44 (CI/release/lint/build/deps 23, docs 4, OS/window system/hardware/UI layout 7, glue with no seam without a src change 5, gone from main 2, feature not fix 2, installer that the fork rules forbid running 1).
- Covered: 64 already have a test that pins the invariant (same commit, or added later, e.g. ed5bcd9 stop-during-discovery, d63c21b/4d4a5a2 default origin at src/config.rs:929). 2e3c24a, 2e6a28e and 8b7c604 had only one example case each, so they got range tests. Untested on main before this: 27c21b7 and 5e12a6f.
- Dropped: 5e12a6f (drain input before close). Its only seam (`SessionWorker`, 57cdfce) postdates the fix, so a test can't fail on its parent: a forward guard, not a regression test.
- Proof rule: the test runs against the fix's parent in a throwaway worktree (temp/P9-454-parent-*). Where the parent can't run the test, the fix hunk is reverted on top of main instead (temp/P9-454-revert).

## New tests

| sha | invariant | testable? | test name | fails without the fix (quoted) | passes on branch |
|---|---|---|---|---|---|
| 27c21b7 | Windows HID collections of one interface (same hardware id + parent instance, any `&ColNN`) with no serial are one device, not duplicates | yes, table over 3 interfaces x 6 collections x case x serial None/"" | `hid::regression_p9_454::windows_collections_of_one_interface_without_a_serial_share_one_key` | hunk revert on main (parent 27c21b7^ doesn't build on the box: glib-sys/gobject-sys need GTK dev libs, an install): `collections of one Windows interface must share a key: \\?\HID#vid_046d&pid_c539&mi_01&Col01#8&2D4D2A3A&0&0004#{...} vs col01 (VID_046D&PID_C539&MI_01, serial None)` | ok |
| 2e3c24a (fork copy 28d2cf1) | No address in fec0::/10 or 64:ff9b:1::/48 is public (remote image fetch can't reach the LAN); global unicast stays public | yes, property over 4096 + 4096 + 1024 generated addresses (seeded xorshift) | `remote_image::regression_p9_454::every_site_local_and_local_use_nat64_address_is_not_public` | real parent 2e3c24a^: `site-local fee0:3072:492:de1b:ef67:8179:9a3b:bfcf (fec0::/10) was judged public` (the fix's own example test only had `fec0::1`) | ok |
| 2e6a28e | An Attack Shark X11 request with a DPI goes to the driver; only polling-only takes the direct feature report | yes, table over 3 PIDs x 4 DPI x 3 polling (33 cases), native-hid fakes | `2e6a28e: every X11 request with a DPI reaches the driver, polling-only takes the direct report` | real parent 2e6a28e^ (fakes copied in): `pid 0xfa55 dpi 400 hz undefined: exit 1, stderr: [native-hid] unexpected error: Error: Attack Shark X11 native DPI control is not implemented yet; polling-only requests are supported.` | ok |
| 8b7c604 | A feature reply drops exactly the echoed report id byte, keeps id-less replies, and asks for 91 bytes (Razer's 90-byte payload + id) | yes, table over 5 ids x 6 lengths (1..90) x echo/no-echo | `8b7c604: feature replies drop exactly the echoed id byte, for every id and payload length up to 90` | hunk revert on main (parent 8b7c604^ has no Handle injection, so the fake default reply runs, wrong reason): `id 1 len 1: echoed id must be stripped` (actual `[1, 2]`, expected `[2]`); length half alone: `id 1: asked for 64 bytes, a 90-byte payload plus its id needs 91` | ok |

## Suites on t3/bug-tests

- `cargo test --locked`: 342 + 53 + 11 pass (main: 340 + 53 + 11). `cargo fmt --check` and `cargo clippy --all-targets -D warnings` clean.
- `cd native-hid && npm test`: 54/54 pass (main had 52 with deps installed; on the box node_modules was missing before this task, Victor OK'd `npm ci` in the scratch worktree, APPROVALS 2026-11-28 17:21 PT).

## Not done / limits

- No cargo-mutants (not installed); one hand mutation (8b7c604 length) is the only extra mutant.
- 5 fixes with real invariants but no seam (223dfdd, 49fa3f8, 082486b, 9b57c35, d894090; plus the bind-first half of 46f837c) would need a small src extraction to test. That's out of scope for a tests-only task, so they're left as candidates.
- Windows paths in the 27c21b7 table are hand-built in the documented `\\?\HID#...&ColNN#<parent>&NNNN#{guid}` form, not captured from a real device [Inference: matches hidapi's Windows path format].
