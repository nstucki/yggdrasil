#!/usr/bin/env bash
#
# regenerate-and-verify.sh — One-shot entrypoint: regenerate in place, then validate.
#
# Regenerates all eight agent files in place (the three Odin agents via
# scripts/generate-odin-agents.sh, the five subagents via
# scripts/generate-subagents.sh), then runs the full local suite
# (scripts/verify.sh) unmodified. Reports one pass/fail result and exits
# accordingly. This is the repo's only mutating convenience script besides
# the two generators themselves — validate.sh and verify.sh stay read-only.
# The generators are deterministic (LC_ALL=C), so on an already-fresh tree
# the run refreshes nothing and the result is byte-identical.
#
# Usage:
#   regenerate-and-verify.sh
#
# Exit code:
#   0  all generated outputs were refreshed and every check passed
#   1  a generator or a check failed
#   2  bad usage (this entrypoint takes no options)

set -euo pipefail

# ---------------------------------------------------------------------------
# Resolve the script's own directory portably, then the repository root.
# This lets the script run correctly regardless of the caller's CWD.
# ---------------------------------------------------------------------------
resolve_script_dir() {
  # Resolve symlinks step-by-step without relying on GNU `readlink -f`.
  local src="${BASH_SOURCE[0]}"
  local dir
  while [ -h "$src" ]; do
    dir=$(cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd)
    src=$(readlink "$src")
    # If $src was a relative symlink, resolve it relative to $dir.
    case "$src" in
      /*) ;;
      *) src="$dir/$src" ;;
    esac
  done
  cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd
}

SCRIPT_DIR=$(resolve_script_dir)

# ---------------------------------------------------------------------------
# Output helpers. Use color only when stdout is a TTY; otherwise emit plain
# text so piped/redirected output contains no raw escape codes.
# ---------------------------------------------------------------------------
if [ -t 1 ]; then
  C_RESET=$'\033[0m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_BLUE=$'\033[34m'
  C_BOLD=$'\033[1m'
else
  C_RESET=""
  C_RED=""
  C_GREEN=""
  C_BLUE=""
  C_BOLD=""
fi

heading()  { printf '%s\n' "${C_BOLD}${C_BLUE}==> $*${C_RESET}"; }
info_msg() { printf '%s\n' "  $*"; }

ODIN_GENERATOR="$SCRIPT_DIR/generate-odin-agents.sh"
SUBAGENT_GENERATOR="$SCRIPT_DIR/generate-subagents.sh"
VERIFY="$SCRIPT_DIR/verify.sh"

# This entrypoint deliberately takes no options: it always regenerates
# everything and runs the full suite (ADR-0010).
if [ "$#" -gt 0 ]; then
  printf 'Error: unexpected argument: %s (this entrypoint takes no options)\n' "$1" >&2
  printf 'Usage: regenerate-and-verify.sh\n' >&2
  exit 2
fi

for required in "$ODIN_GENERATOR" "$SUBAGENT_GENERATOR" "$VERIFY"; do
  if [ ! -f "$required" ]; then
    printf 'Error: required script not found: %s\n' "$required" >&2
    exit 1
  fi
done

# ---------------------------------------------------------------------------
# Step 1: regenerate all generated outputs in place. The generators are the
# only scripts that write to agents/; this entrypoint adds no write of its
# own beyond invoking them (the contract boundary of ADR-0010).
# ---------------------------------------------------------------------------
run_generator() {
  local script="$1"
  info_msg "running: scripts/$(basename "$script")"
  if ! bash "$script"; then
    printf '%s\n' "${C_BOLD}${C_RED}RESULT: FAIL (a generator failed: scripts/$(basename "$script") — nothing was validated)${C_RESET}"
    exit 1
  fi
}

heading "Regenerating agents/ (3 Odin agents + 5 subagents, in place)"
run_generator "$ODIN_GENERATOR"
run_generator "$SUBAGENT_GENERATOR"

# ---------------------------------------------------------------------------
# Step 2: run the full local suite, unmodified, and report one result.
# ---------------------------------------------------------------------------
heading "Running the full suite (scripts/verify.sh)"
if bash "$VERIFY"; then
  printf '%s\n' "${C_BOLD}${C_GREEN}RESULT: PASS (8 agent files regenerated; full suite green)${C_RESET}"
  exit 0
else
  printf '%s\n' "${C_BOLD}${C_RED}RESULT: FAIL (agents regenerated; the suite failed — fix the failures above, then re-run: scripts/regenerate-and-verify.sh)${C_RESET}"
  exit 1
fi
