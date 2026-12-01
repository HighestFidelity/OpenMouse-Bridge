#!/usr/bin/env bash
# Offline checks for the OpenMouse-Bridge fork (fmt, test, clippy linux + windows-gnu, node).
# Usage: checks.sh [repo-dir] [out-file] [--fast]
# Last line: RESULT: PASS | RESULT: FAIL <steps> | RESULT: INCOMPLETE <steps>. Exit 0 only on PASS.
set -u
FAST=0; POS=()
for a in "$@"; do
  case "$a" in
    --fast) FAST=1 ;;
    -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
    *) POS+=("$a") ;;
  esac
done
REPO="${POS[0]:-$(git rev-parse --show-toplevel 2>/dev/null)}"
[ -n "$REPO" ] && [ -d "$REPO" ] || { echo "RESULT: FAIL repo (no repo dir: '${REPO}')"; exit 2; }
REPO="$(cd "$REPO" && pwd)"
COMMON="$(cd "$REPO" && git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)"
[ -n "$COMMON" ] || { echo "RESULT: FAIL repo (not a git repo: $REPO)"; exit 2; }
MAIN="$(dirname "$COMMON")"
mkdir -p "$MAIN/temp"
OUT="${POS[1]:-$MAIN/temp/omb-checks-$(date +%Y%m%d-%H%M).out}"
mkdir -p "$(dirname "$OUT")"
export PATH="$HOME/.cargo/bin:$PATH"
export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-$MAIN/temp/omb-target}"
case "$CARGO_TARGET_DIR" in
  /tmp/*|"$HOME"|"$HOME"/*)
    # $HOME is /home/claude; only the bare home dir and non-workspace paths are banned
    case "$CARGO_TARGET_DIR" in "$HOME"/data/*|"$HOME"/workspace/*) ;; *)
      echo "RESULT: FAIL target (CARGO_TARGET_DIR under /tmp or ~/: $CARGO_TARGET_DIR)"; exit 2 ;;
    esac ;;
esac
WIN_TARGET="${CARGO_TARGET_DIR}-win"

FAILED=(); NOTRUN=()

# run_step <name> <filter-regex> <head-lines|0> <cmd...>: real rc via PIPESTATUS
run_step() {
  local name="$1" filt="$2" lines="$3"; shift 3
  local tmp rc
  tmp="$(mktemp "$MAIN/temp/.omb-step-XXXXXX")"
  "$@" >"$tmp" 2>&1; rc=$?
  echo "== $name rc=$rc"
  if [ "$lines" -gt 0 ]; then grep -E "$filt" "$tmp" | head -n "$lines"; else grep -E "$filt" "$tmp"; fi
  if [ "$rc" -ne 0 ]; then
    FAILED+=("$name")
    echo "-- $name tail:"; tail -n 15 "$tmp"
  fi
  rm -f "$tmp"
}

fail_step() { echo "== $1 rc=FAIL"; echo "$2"; FAILED+=("$1"); }
notrun_step() { echo "== $1 rc=NOT-RUN"; echo "NOT RUN $1: $2"; NOTRUN+=("$1"); }

main() {
  echo "repo=$REPO head=$(git -C "$REPO" rev-parse --short HEAD) fast=$FAST"
  echo "CARGO_TARGET_DIR=$CARGO_TARGET_DIR"
  echo "out=$OUT"
  cd "$REPO" || exit 2
  if command -v cargo >/dev/null 2>&1; then
    run_step fmt '^(Diff in|error)' 20 cargo fmt --check
    run_step test '^test result|FAILED|panicked|^error' 0 cargo test --locked
    if [ "$FAST" -eq 0 ]; then
      run_step clippy-linux '^(error|warning)|Finished' 5 \
        cargo clippy --locked --all-targets -- -D warnings
      local sysroot
      sysroot="$(rustc --print sysroot 2>/dev/null)"
      if [ -n "$sysroot" ] && [ -d "$sysroot/lib/rustlib/x86_64-pc-windows-gnu" ]; then
        run_step clippy-windows-gnu '^(error|warning)|Finished' 5 \
          env CARGO_TARGET_DIR="$WIN_TARGET" cargo clippy --locked --all-targets \
          --target x86_64-pc-windows-gnu -- -D warnings
      else
        fail_step clippy-windows-gnu "rust target x86_64-pc-windows-gnu not installed (sysroot: ${sysroot:-none})"
      fi
    fi
  else
    for s in fmt test; do fail_step "$s" "cargo not found on PATH"; done
    [ "$FAST" -eq 0 ] && for s in clippy-linux clippy-windows-gnu; do fail_step "$s" "cargo not found on PATH"; done
  fi
  if command -v node >/dev/null 2>&1; then
    run_step node-scripts '^# (pass|fail)' 0 bash -c 'node --test .github/scripts/*.test.mjs'
    if [ -d native-hid/node_modules ]; then
      run_step native-hid '^# (pass|fail|tests)' 0 bash -c 'cd native-hid && timeout 300 npm test'
    else
      notrun_step native-hid "node_modules missing (npm ci needs Victor's OK)"
    fi
  else
    fail_step node-scripts "node not found on PATH"
    fail_step native-hid "node not found on PATH"
  fi
  if [ "${#FAILED[@]}" -gt 0 ]; then
    echo "RESULT: FAIL ${FAILED[*]}"; return 1
  elif [ "${#NOTRUN[@]}" -gt 0 ]; then
    echo "RESULT: INCOMPLETE ${NOTRUN[*]}"; return 3
  fi
  echo "RESULT: PASS"; return 0
}

echo "out: $OUT"
main 2>&1 | tee "$OUT"
exit "${PIPESTATUS[0]}"
