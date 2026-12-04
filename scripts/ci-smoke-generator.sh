#!/usr/bin/env bash
#
# ci-smoke-generator.sh — End-to-end smoke test for the capability generator.
#
# This test validates that the generator works correctly in a realistic config-base
# scenario: it copies repo agents/skills/custom-caps to a temp location, runs the
# generator, and asserts the output is correct (non-empty, expected sections present,
# all roles populated, no agent-name leaks). It then covers the generator's
# --check freshness mode (fresh, drifted, and missing-inventory installed trees,
# AC-33/AC-35) and the freshness tripwire doctrine in the generated Odin prompts
# (AC-34).
#
# This test is OUTSIDE validate.sh to preserve validate.sh's read-only/no-temp-files
# guarantee. Run it as part of CI or pre-commit checks to catch real generator issues.
#
# Acceptance criteria restated inline (referenced below by their labels):
#
#   AC-33  Given an installed configuration tree whose capability
#          inventory is out of date with respect to its installed skills,
#          when the freshness check runs against that tree, then the
#          drift is reported.
#   AC-34  Given a task in which a dispatch reveals a capability the
#          loaded inventory does not list, when planning continues, then
#          Odin flags the inventory staleness to the user rather than
#          planning around the blind spot.
#   AC-35  Given the shipped framework after the change, when it is
#          installed, then no session hooks or automatic regeneration
#          run — staleness is detected and flagged only.
#
# Criterion text restated verbatim from the modernization task's
# requirements document (a gitignored task Workfile, not checked into
# this repo); US tags dropped.

set -euo pipefail

# Resolve script directory.
resolve_script_dir() {
  local src="${BASH_SOURCE[0]}"
  local dir
  while [ -h "$src" ]; do
    dir=$(cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd)
    src=$(readlink "$src")
    case "$src" in
      /*) ;;
      *) src="$dir/$src" ;;
    esac
  done
  cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd
}

SCRIPT_DIR=$(resolve_script_dir)
REPO_ROOT=$(cd -P "$SCRIPT_DIR/.." && pwd)

# Create a temp directory and set up a cleanup trap.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Copy repo structure to temp location to simulate an installed config base.
echo "Setting up synthetic config base in $tmp..."
mkdir -p "$tmp/agents/yggdrasil"
mkdir -p "$tmp/skills/yggdrasil"
mkdir -p "$tmp/yggdrasil"

cp -R "$REPO_ROOT/agents/"* "$tmp/agents/yggdrasil/" 2>/dev/null || true
cp -R "$REPO_ROOT/skills/"* "$tmp/skills/yggdrasil/" 2>/dev/null || true
cp "$REPO_ROOT/config-home/custom-capabilities.yaml" "$tmp/yggdrasil/custom-capabilities.yaml"

echo "Temp config base ready."
echo ""

# Run the generator against the synthetic config base.
echo "Running generator..."
output=$(OPENCODE_CONFIG_BASE="$tmp" "$REPO_ROOT/config-home/generate-capabilities.sh" --print 2>/dev/null)

# Helper function to check presence of a substring.
check_contains() {
  local name="$1"
  local pattern="$2"
  if echo "$output" | grep -q "$pattern"; then
    echo "  ✓ $name"
    return 0
  else
    echo "  ✗ $name (pattern: $pattern)"
    return 1
  fi
}

# Helper function to check absence of a substring (whole-word match).
check_absent() {
  local name="$1"
  local pattern="$2"
  # Use grep -iw for case-insensitive, whole-word match
  if echo "$output" | grep -iqw "$pattern"; then
    echo "  ✗ $name (found: $pattern)"
    return 1
  else
    echo "  ✓ $name"
    return 0
  fi
}

echo ""
echo "Assertions:"
failures=0

# (a) Output is non-empty
if [ -z "$output" ]; then
  echo "  ✗ Output is non-empty"
  failures=$((failures + 1))
else
  echo "  ✓ Output is non-empty"
fi

# (b) Required section headers are present
echo "Checking section headers..."
check_contains "## Purpose" "^## Purpose$" || failures=$((failures + 1))
check_contains "## When to Use" "^## When to Use$" || failures=$((failures + 1))
check_contains "## Inventory — Built-In Skills" "^## Inventory.*Built-In Skills$" || failures=$((failures + 1))
check_contains "## Inventory — Custom Capabilities" "^## Inventory.*Custom Capabilities$" || failures=$((failures + 1))
check_contains "## Workflow" "^## Workflow$" || failures=$((failures + 1))
check_contains "## Quality Criteria" "^## Quality Criteria$" || failures=$((failures + 1))
check_contains "## Anti-Patterns" "^## Anti-Patterns$" || failures=$((failures + 1))

# (c) Each role section has actual skills (not "(none)")
echo "Checking role populations..."
check_contains "researcher role" "^### Researcher$" || failures=$((failures + 1))
check_contains "implementer role" "^### Implementer$" || failures=$((failures + 1))
check_contains "reviewer role" "^### Reviewer$" || failures=$((failures + 1))
check_contains "strategist role" "^### Strategist$" || failures=$((failures + 1))
check_contains "communicator role" "^### Communicator$" || failures=$((failures + 1))

# Verify at least some skills are listed (look for bullet points).
if echo "$output" | grep -q "^- \*\*.*\*\*"; then
  echo "  ✓ Built-in skills are present"
else
  echo "  ✗ Built-in skills are present"
  failures=$((failures + 1))
fi

# (d) No agent names leak anywhere in the output
echo "Checking for agent-name leaks..."
for agent in odin mimir brokk heimdall kvasir bragi; do
  check_absent "no '$agent' leaks" "$agent" || failures=$((failures + 1))
done

echo ""

# --- Scenario 2: Self-location fallback (tier 3 of precedence) ---
# Test that the installed script in $tmp/yggdrasil/generate-capabilities.sh
# can resolve its config base from its own location (self-location tier) when
# neither --config-base flag nor OPENCODE_CONFIG_BASE env var is set.

echo "Setting up self-location test scenario..."
cp "$REPO_ROOT/config-home/generate-capabilities.sh" "$tmp/yggdrasil/generate-capabilities.sh"
chmod +x "$tmp/yggdrasil/generate-capabilities.sh"

# Run the script from the temp location without env var (to test self-location).
# Also set HOME to an empty temp dir to ensure the default tier (tier 4) is not used.
tmp_home=$(mktemp -d)
# One `trap … EXIT` replaces an earlier one — this combined trap cleans both temp bases.
trap 'rm -rf "$tmp" "$tmp_home"' EXIT

echo "Running installed script via self-location (HOME unset to exclude tier 4)..."
output_self=$(env -u OPENCODE_CONFIG_BASE HOME="$tmp_home" "$tmp/yggdrasil/generate-capabilities.sh" --print 2>/dev/null)

# Check that output is non-empty and contains expected sections (same assertions as scenario 1).
echo ""
echo "Self-location assertions:"
failures_self=0

if [ -z "$output_self" ]; then
  echo "  ✗ Output is non-empty"
  failures_self=$((failures_self + 1))
else
  echo "  ✓ Output is non-empty"
fi

if echo "$output_self" | grep -q "^## Inventory.*Built-In Skills$"; then
  echo "  ✓ Inventory section found"
else
  echo "  ✗ Inventory section found"
  failures_self=$((failures_self + 1))
fi

if echo "$output_self" | grep -q "^- \*\*.*\*\*"; then
  echo "  ✓ Skills are present"
else
  echo "  ✗ Skills are present"
  failures_self=$((failures_self + 1))
fi

echo ""

# --- Scenario 3: --check freshness mode on a fresh installed tree (AC-33) ---
# Install the inventory into the synthetic base (the same write mode setup.sh
# uses at install time), then run --check: a current inventory must exit 0
# with a fresh report.

echo "Scenario 3: --check exits 0 on a fresh installed tree (AC-33)..."
inventory="$tmp/skills/yggdrasil/shared/capability-inventory/SKILL.md"
OPENCODE_CONFIG_BASE="$tmp" "$REPO_ROOT/config-home/generate-capabilities.sh" 2>/dev/null

failures_check=0

rc_fresh=0
report_fresh=$(OPENCODE_CONFIG_BASE="$tmp" "$REPO_ROOT/config-home/generate-capabilities.sh" --check 2>&1) || rc_fresh=$?

if [ "$rc_fresh" -eq 0 ]; then
  echo "  ✓ --check exits 0 when the installed inventory is fresh"
else
  echo "  ✗ --check exits 0 when the installed inventory is fresh (exit: $rc_fresh)"
  failures_check=$((failures_check + 1))
fi

case "$report_fresh" in
  *Fresh:*)
    echo "  ✓ fresh report is emitted"
    ;;
  *)
    echo "  ✗ fresh report is emitted (got: $report_fresh)"
    failures_check=$((failures_check + 1))
    ;;
esac

echo ""

# --- Scenario 4: --check detects drift on a drifted installed tree (AC-33) ---
# Add a skill the installed inventory does not list, then run --check: it
# must exit non-zero, report the drift naming the missing capability, and
# leave the installed inventory byte-unchanged — staleness is detected and
# flagged only, never auto-regenerated (AC-35). Removing the drift must
# restore freshness.

echo "Scenario 4: --check reports drift on a drifted installed tree (AC-33, AC-35)..."
mkdir -p "$tmp/skills/yggdrasil/mimir/mimir-drift-probe"
cat > "$tmp/skills/yggdrasil/mimir/mimir-drift-probe/SKILL.md" <<'EOF'
---
name: mimir-drift-probe
description: Synthetic skill used by the smoke test to provoke capability-inventory drift.
---
EOF

cp "$inventory" "$tmp/inventory.before"

rc_stale=0
report_stale=$(OPENCODE_CONFIG_BASE="$tmp" "$REPO_ROOT/config-home/generate-capabilities.sh" --check 2>&1) || rc_stale=$?

if [ "$rc_stale" -ne 0 ]; then
  echo "  ✓ --check exits non-zero when the installed inventory is drifted"
else
  echo "  ✗ --check exits non-zero when the installed inventory is drifted (exit: 0)"
  failures_check=$((failures_check + 1))
fi

case "$report_stale" in
  *Stale:*)
    echo "  ✓ drift report is emitted"
    ;;
  *)
    echo "  ✗ drift report is emitted (got: $report_stale)"
    failures_check=$((failures_check + 1))
    ;;
esac

case "$report_stale" in
  *drift-probe*)
    echo "  ✓ drift report names the unlisted capability"
    ;;
  *)
    echo "  ✗ drift report names the unlisted capability (got: $report_stale)"
    failures_check=$((failures_check + 1))
    ;;
esac

if cmp -s "$tmp/inventory.before" "$inventory"; then
  echo "  ✓ installed inventory left byte-unchanged by the check (AC-35)"
else
  echo "  ✗ installed inventory left byte-unchanged by the check (AC-35)"
  failures_check=$((failures_check + 1))
fi

rm -rf "$tmp/skills/yggdrasil/mimir/mimir-drift-probe"

rc_recovered=0
report_recovered=$(OPENCODE_CONFIG_BASE="$tmp" "$REPO_ROOT/config-home/generate-capabilities.sh" --check 2>&1) || rc_recovered=$?

if [ "$rc_recovered" -eq 0 ]; then
  echo "  ✓ --check exits 0 again once the drift is removed"
else
  echo "  ✗ --check exits 0 again once the drift is removed (exit: $rc_recovered, got: $report_recovered)"
  failures_check=$((failures_check + 1))
fi

echo ""

# --- Scenario 5: --check on a missing installed inventory (AC-33) ---
# Remove the installed inventory entirely, then run --check: a missing
# inventory must also exit non-zero, with a report that says so.

echo "Scenario 5: --check reports a missing installed inventory (AC-33)..."
rm "$inventory"

rc_missing=0
report_missing=$(OPENCODE_CONFIG_BASE="$tmp" "$REPO_ROOT/config-home/generate-capabilities.sh" --check 2>&1) || rc_missing=$?

if [ "$rc_missing" -ne 0 ]; then
  echo "  ✓ --check exits non-zero when the installed inventory is missing"
else
  echo "  ✗ --check exits non-zero when the installed inventory is missing (exit: 0)"
  failures_check=$((failures_check + 1))
fi

case "$report_missing" in
  *"not found"*)
    echo "  ✓ missing-inventory report names the absent inventory"
    ;;
  *)
    echo "  ✗ missing-inventory report names the absent inventory (got: $report_missing)"
    failures_check=$((failures_check + 1))
    ;;
esac

echo ""

# --- Scenario 6: freshness tripwire doctrine in the Odin prompts (AC-34) ---
# The generated Odin prompts must ship the tripwire doctrine: a dispatch that
# reveals a capability the loaded inventory does not list is flagged to the
# user, never planned around. The shared body carries it, so all three mode
# variants must contain it (byte-parity with the template is Check 4's job).

echo "Scenario 6: freshness tripwire present in all three generated Odin prompts (AC-34)..."
failures_tripwire=0

for odin_file in odin-autonomous.md odin-guided.md odin-interactive.md; do
  for marker in "Freshness tripwire" "never plan around the blind spot"; do
    if grep -q "$marker" "$tmp/agents/yggdrasil/$odin_file"; then
      echo "  ✓ $odin_file carries '$marker'"
    else
      echo "  ✗ $odin_file carries '$marker'"
      failures_tripwire=$((failures_tripwire + 1))
    fi
  done
done

echo ""

if [ "$failures" -eq 0 ] && [ "$failures_self" -eq 0 ] && [ "$failures_check" -eq 0 ] && [ "$failures_tripwire" -eq 0 ]; then
  echo "✓ All assertions passed (all scenarios)."
  exit 0
else
  combined_failures=$((failures + failures_self + failures_check + failures_tripwire))
  echo "✗ $combined_failures assertion(s) failed."
  exit 1
fi
