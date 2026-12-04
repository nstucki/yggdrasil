#!/usr/bin/env bash
#
# ci-smoke-setup.sh — Behavioral smoke test for the setup.sh installer.
#
# Executes setup.sh for real against throwaway config bases (mktemp -d) and
# pins the ratified clean-replace installer semantics (TDD plan 06, derived
# ACs D1-D9 from the ratified strategy, 02-strategy.md Delta 3 / R.16):
#
#   AC-D1  deletion ownership — a destination file is deleted iff its mapped
#          repo path was ever shipped in HEAD-reachable history AND its
#          content hash matches one of that path's historical blob hashes;
#          emptied parent directories are pruned up to (not including) the
#          namespace roots; the generated capability-inventory is never a
#          candidate and is regenerated every install.
#   AC-D2  conservative fallback when history is unusable (no .git, shallow
#          clone): live-check agents/commands only, skills add-only, loud
#          notice printed.
#   AC-D3  plain overwrite in all three trees; zero *.bak.* minted.
#   AC-D4  legacy epoch-pattern .bak sweep, confined to the two provenance
#          trees (agents/, commands/); non-epoch and out-of-provenance .bak
#          files preserved.
#   AC-D5  --dry-run lists reconcile and sweep candidates, deletes nothing,
#          writes nothing.
#   AC-D6  STALE_SKILL_DIRS retired; all eight of its historical paths are
#          cleaned by AC-D1 on the first install (no bootstrap).
#   AC-D7  header/usage/prompt/README promises state clean-replace and plain
#          overwrite honestly; non-tty exit-1 gating preserved.
#   AC-D9  user content preserved in every mode: custom-capabilities.yaml
#          never touched; never-shipped skills and content-diverged files
#          never deleted.
#
# Historical "untouched artifact" fixtures are planted from blob SHAs of this
# repository's HEAD-reachable history: an untouched artifact is byte-identical
# to a blob its mapped repo path once shipped, so its git hash matches history
# exactly as a real stale leftover would. The SHAs are pinned constants — a
# history rewrite invalidates them by definition.
#
# stdin is never a terminal in CI or under the verify.sh harness, so every
# interactive-accepting run passes -y (setup.sh exits 1 on non-tty stdin
# without -y — pinned in Scenario 0).
#
# This test is OUTSIDE validate.sh to preserve validate.sh's read-only
# guarantee (same placement rule as the other ci-smoke-*.sh tests).

set -euo pipefail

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
REPO_ROOT=$(cd -P "$SCRIPT_DIR/.." >/dev/null 2>&1 && pwd)
SETUP="$REPO_ROOT/setup.sh"

cd "$REPO_ROOT"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
home="$tmp/home"
mkdir -p "$home"

failures=0
ok_msg()  { printf '  ✓ %s\n' "$1"; }
bad_msg() { printf '  ✗ %s\n' "$1"; failures=$((failures + 1)); }

# expect_rc <expected> <actual> <label>
expect_rc() {
  if [ "$2" -eq "$1" ]; then
    ok_msg "$3"
  else
    bad_msg "$3 (expected exit $1, got $2)"
  fi
}

# expect_present <path> <label>
expect_present() {
  if [ -e "$1" ]; then
    ok_msg "$2"
  else
    bad_msg "$2 (missing: $1)"
  fi
}

# expect_absent <path> <label>
expect_absent() {
  if [ ! -e "$1" ]; then
    ok_msg "$2"
  else
    bad_msg "$2 (still present: $1)"
  fi
}

RUN_RC=0
RUN_OUT=""
# run_setup <script> [args...] — isolated HOME, stdin from /dev/null, combined
# output captured in RUN_OUT, exit status in RUN_RC.
run_setup() {
  local script="$1"; shift
  local rc=0
  RUN_OUT=$(HOME="$home" bash "$script" "$@" </dev/null 2>&1) || rc=$?
  RUN_RC=$rc
}

# plant_blob <blob-sha> <destination> — materialize a historical blob as an
# on-disk file (an untouched artifact of the path that once shipped it).
plant_blob() {
  mkdir -p "$(dirname "$2")"
  git show "$1" > "$2"
}

echo "Testing setup.sh clean-replace installer..."
echo "Repo root: $REPO_ROOT"

# ── Scenario 0 — non-tty gating and CLI exit codes (AC-D7) ────────────────────

echo ""
echo "Scenario 0 — non-tty gating and CLI exit codes (AC-D7):"

base0="$tmp/base0"
mkdir -p "$base0"
run_setup "$SETUP" -c "$base0"
expect_rc 1 "$RUN_RC" "AC-D7: non-tty stdin without -y exits 1"
if [ -n "$(ls -A "$base0" 2>/dev/null)" ]; then
  bad_msg "AC-D7: the gate fires before any write (base left untouched)"
else
  ok_msg "AC-D7: the gate fires before any write (base left untouched)"
fi
run_setup "$SETUP" --definitely-not-an-option -c "$base0"
expect_rc 2 "$RUN_RC" "AC-D7: unknown option still exits 2"

# ── Scenario 1 — fresh install with -y (install contract) ────────────────────

echo ""
echo "Scenario 1 — fresh install with -y:"

base1="$tmp/base1"
mkdir -p "$base1"
run_setup "$SETUP" -y -c "$base1"
expect_rc 0 "$RUN_RC" "fresh -y install exits 0"

repo_agents=$(find "$REPO_ROOT/agents" -type f -name '*.md' | wc -l)
base_agents=$(find "$base1/agents/yggdrasil" -type f -name '*.md' | wc -l)
if [ "$base_agents" -eq "$repo_agents" ]; then
  ok_msg "all ${repo_agents} agent files installed"
else
  bad_msg "all ${repo_agents} agent files installed (found ${base_agents})"
fi

repo_cmds=$(find "$REPO_ROOT/commands/yggdrasil" -type f -name '*.md' | wc -l)
base_cmds=$(find "$base1/commands/yggdrasil" -type f -name '*.md' | wc -l)
if [ "$base_cmds" -eq "$repo_cmds" ]; then
  ok_msg "all ${repo_cmds} command files installed"
else
  bad_msg "all ${repo_cmds} command files installed (found ${base_cmds})"
fi

repo_skills=$(find "$REPO_ROOT/skills" -type f -name 'SKILL.md' | wc -l)
base_skills=$(find "$base1/skills/yggdrasil" -type f -name 'SKILL.md' | wc -l)
if [ "$base_skills" -eq $((repo_skills + 1)) ]; then
  ok_msg "all ${repo_skills} skills installed plus the generated inventory"
else
  bad_msg "all ${repo_skills} skills installed plus the generated inventory (found ${base_skills})"
fi

agent_drift=0
for f in "$REPO_ROOT"/agents/*.md; do
  if ! diff -q "$f" "$base1/agents/yggdrasil/$(basename "$f")" >/dev/null 2>&1; then
    agent_drift=1
  fi
done
if [ "$agent_drift" -eq 0 ]; then
  ok_msg "installed agent files are byte-identical to the repo"
else
  bad_msg "installed agent files are byte-identical to the repo"
fi

expect_present "$base1/skills/yggdrasil/shared/capability-inventory/SKILL.md" \
  "generated capability-inventory installed"
expect_present "$base1/yggdrasil/generate-capabilities.sh" \
  "capability generator installed"
expect_present "$base1/yggdrasil/custom-capabilities.yaml" \
  "custom-capabilities scaffold installed"

# ── Scenario 2 — clean-replace upgrade over planted fixtures ─────────────────

echo ""
echo "Scenario 2 — clean-replace upgrade over planted fixtures (AC-D1, D3, D6, D9):"

# Untouched historical artifacts at 7 of the 8 retired STALE_SKILL_DIRS
# paths, planted with each path's FINAL historical blob (provenance of every
# SHA: this repo's HEAD-reachable history — mimir-engineering-context and
# heimdall-engineering-review ceased at 4b24c12, the rest at d43c91d). The
# 8th path, odin-tdd-workflow, is the diverged-user-file fixture below.
plant_blob ce55db0a1bd7bc412f27bdcb1aa9bc0c053033cf \
  "$base1/skills/yggdrasil/engineering/mimir-engineering-context/SKILL.md"
plant_blob 089d98cec21db6bc414f074f844fcd0c71fbbfda \
  "$base1/skills/yggdrasil/engineering/heimdall-engineering-review/SKILL.md"
plant_blob fda36eec375725671902018980685a5e20edac97 \
  "$base1/skills/yggdrasil/engineering/kvasir-tdd-planning/SKILL.md"
plant_blob e670a2d80e29d76a1495ac6975d21f19107350d4 \
  "$base1/skills/yggdrasil/engineering/mimir-tdd-context/SKILL.md"
plant_blob 30d716667dbd18991736033cdafcdd0a9540b2e8 \
  "$base1/skills/yggdrasil/engineering/heimdall-tdd-review/SKILL.md"
plant_blob 63f554c7e3f3055a345c135482a2344049d4b78c \
  "$base1/skills/yggdrasil/engineering/brokk-test-driven-development/SKILL.md"

# Byte-identity fixture (context review 05 §3.4): plant the retired path's
# final historical blob 8109181932a9eebd0bf2cafafd107d2d54f577ec (last
# shipped at d43c91d^, renamed away by d43c91d) directly, NOT a copy of the
# live skills/tdd/brokk-tdd-commit/SKILL.md. The two were byte-identical
# when this fixture was written, but any legitimate edit to the live file
# breaks that identity and turns the untouched artifact into an apparent
# user divergence; planting the blob decouples the fixture from the live
# file's content, like every other untouched-artifact fixture above.
plant_blob 8109181932a9eebd0bf2cafafd107d2d54f577ec \
  "$base1/skills/yggdrasil/engineering/brokk-tdd-commit/SKILL.md"

# User-authored diverged file at the 8th retired path: historical final blob
# 263a1c5684ca9299a06551cd6f75582e61b9ccc1 plus local user edits — its content
# hash matches NO historical blob of the path, so it is user-owned (R.17).
diverged="$base1/skills/yggdrasil/engineering/odin-tdd-workflow/SKILL.md"
plant_blob 263a1c5684ca9299a06551cd6f75582e61b9ccc1 "$diverged"
printf '\nuser customization (smoke fixture)\n' >> "$diverged"

# Untouched historical artifact at a retired path NO purge list ever covered
# (retired agent agents/eitri.md, final blob at d7cc5607^).
plant_blob f8571723c882c2ed47749d76cf8e2cfb75c6ab4c "$base1/agents/yggdrasil/eitri.md"

# Untouched historical artifact at a retired SLUG under a live feature
# directory — skills/bragi still ships bragi-question-formulation,
# bragi-presentation-structuring and bragi-tradeoff-communication; only the
# slug bragi-council-adversary is retired (its successor lives under
# skills/deliberation/). Pins deletion of the artifact plus pruning of the
# emptied slug directory, while the live feature dir must survive.
plant_blob 7b51b91f2025088219e8a7dbcb3a80c48d2377ee \
  "$base1/skills/yggdrasil/bragi/bragi-council-adversary/SKILL.md"

# User-authored never-shipped skill inside the managed tree (the documented
# customization location).
mkdir -p "$base1/skills/yggdrasil/mimir/mimir-smoke-user-skill"
cat > "$base1/skills/yggdrasil/mimir/mimir-smoke-user-skill/SKILL.md" <<'EOF'
---
name: mimir-smoke-user-skill
description: user-authored smoke fixture skill, never shipped upstream
---

# User-authored fixture

This file must survive every install in every mode.
EOF

# Symlink at a retired path — deletion must refuse links (R.4 guard 2).
precious="$tmp/precious-target.txt"
echo "user data behind the link (smoke fixture)" > "$precious"
link_path="$base1/skills/yggdrasil/brokk/brokk-api-design/SKILL.md"
mkdir -p "$(dirname "$link_path")"
ln -s "$precious" "$link_path"

# User-modified custom-capabilities.yaml (must be preserved verbatim).
printf 'smoke-user-grant-marker: true\n' >> "$base1/yggdrasil/custom-capabilities.yaml"
caps_before="$tmp/caps-before"
cp "$base1/yggdrasil/custom-capabilities.yaml" "$caps_before"

# Tampered generated inventory (must be regenerated, never deleted-and-lost).
printf 'GARBAGE TAMPER (smoke fixture)\n' \
  > "$base1/skills/yggdrasil/shared/capability-inventory/SKILL.md"

# Locally-modified managed files in all three trees (plain overwrite, no .bak).
mod_agent="$base1/agents/yggdrasil/$(basename "$(find "$REPO_ROOT/agents" -type f -name '*.md' | sort | head -1)")"
mod_agent_src="$REPO_ROOT/agents/$(basename "$mod_agent")"
printf '\nlocal-edit marker (smoke fixture)\n' >> "$mod_agent"
mod_cmd=$(find "$base1/commands/yggdrasil" -type f -name '*.md' | sort | head -1)
mod_cmd_src="${REPO_ROOT}/commands/yggdrasil/${mod_cmd#"$base1/commands/yggdrasil/"}"
printf '\nlocal-edit marker (smoke fixture)\n' >> "$mod_cmd"
mod_skill="$base1/skills/yggdrasil/research/odin-research-workflow/SKILL.md"
printf '\nlocal-edit marker (smoke fixture)\n' >> "$mod_skill"

run_setup "$SETUP" -y -c "$base1"
expect_rc 0 "$RUN_RC" "upgrade over non-empty base with -y exits 0"

for slug in mimir-engineering-context heimdall-engineering-review \
            kvasir-tdd-planning mimir-tdd-context heimdall-tdd-review \
            brokk-test-driven-development; do
  expect_absent "$base1/skills/yggdrasil/engineering/$slug/SKILL.md" \
    "AC-D1/D6: untouched artifact at retired path engineering/$slug deleted"
done
expect_absent "$base1/skills/yggdrasil/engineering/brokk-tdd-commit/SKILL.md" \
  "AC-D1/D6: untouched artifact at retired path engineering/brokk-tdd-commit deleted (byte-identity fixture)"
expect_absent "$base1/skills/yggdrasil/engineering/brokk-tdd-commit" \
  "AC-D1: emptied retired dir brokk-tdd-commit pruned"

expect_absent "$base1/agents/yggdrasil/eitri.md" \
  "AC-D1: untouched artifact at retired agent path agents/eitri.md deleted (no purge list)"
case "$RUN_OUT" in
  *eitri*) ok_msg "AC-D1: the eitri.md removal is reported in the output" ;;
  *) bad_msg "AC-D1: the eitri.md removal is reported in the output" ;;
esac

expect_absent "$base1/skills/yggdrasil/bragi/bragi-council-adversary/SKILL.md" \
  "AC-D1: untouched artifact at retired slug path skills/bragi/bragi-council-adversary deleted"
expect_absent "$base1/skills/yggdrasil/bragi/bragi-council-adversary" \
  "AC-D1: emptied retired slug dir bragi-council-adversary pruned"
expect_present "$base1/skills/yggdrasil/bragi/bragi-question-formulation/SKILL.md" \
  "AC-D1: live feature dir bragi/ survives beside the prune (shipped skills intact)"

expect_present "$diverged" \
  "AC-D1/D9: user-authored diverged file at retired path odin-tdd-workflow kept"
if [ -f "$diverged" ] && grep -q 'user customization (smoke fixture)' "$diverged"; then
  ok_msg "AC-D9: the diverged file's content is intact"
else
  bad_msg "AC-D9: the diverged file's content is intact"
fi

expect_present "$base1/skills/yggdrasil/mimir/mimir-smoke-user-skill/SKILL.md" \
  "AC-D9: never-shipped user-added skill kept"

if [ -L "$link_path" ]; then
  ok_msg "AC-D1: symlink at a stale path refused (link preserved)"
else
  bad_msg "AC-D1: symlink at a stale path refused (link preserved)"
fi
if grep -q 'user data behind the link (smoke fixture)' "$precious"; then
  ok_msg "AC-D1: the symlink target is untouched"
else
  bad_msg "AC-D1: the symlink target is untouched"
fi
case "$RUN_OUT" in
  *[Ss]ymlink*) ok_msg "AC-D1: the symlink refusal is warned in the output" ;;
  *) bad_msg "AC-D1: the symlink refusal is warned in the output" ;;
esac

if cmp -s "$caps_before" "$base1/yggdrasil/custom-capabilities.yaml"; then
  ok_msg "AC-D9: custom-capabilities.yaml preserved byte-for-byte"
else
  bad_msg "AC-D9: custom-capabilities.yaml preserved byte-for-byte"
fi

if grep -q '^## Purpose' "$base1/skills/yggdrasil/shared/capability-inventory/SKILL.md" \
  && ! grep -q 'GARBAGE TAMPER' "$base1/skills/yggdrasil/shared/capability-inventory/SKILL.md"; then
  ok_msg "AC-D1: tampered generated inventory regenerated (never a candidate)"
else
  bad_msg "AC-D1: tampered generated inventory regenerated (never a candidate)"
fi

if diff -q "$mod_agent_src" "$mod_agent" >/dev/null 2>&1; then
  ok_msg "AC-D3: locally-modified agent file overwritten byte-identical to source"
else
  bad_msg "AC-D3: locally-modified agent file overwritten byte-identical to source"
fi
if diff -q "$mod_cmd_src" "$mod_cmd" >/dev/null 2>&1; then
  ok_msg "AC-D3: locally-modified command file overwritten byte-identical to source"
else
  bad_msg "AC-D3: locally-modified command file overwritten byte-identical to source"
fi
if diff -q "$REPO_ROOT/skills/research/odin-research-workflow/SKILL.md" "$mod_skill" >/dev/null 2>&1; then
  ok_msg "AC-D3: locally-modified skill file overwritten byte-identical to source"
else
  bad_msg "AC-D3: locally-modified skill file overwritten byte-identical to source"
fi
bak_minted=$(find "$base1" -type f -name '*.bak.*' | wc -l)
if [ "$bak_minted" -eq 0 ]; then
  ok_msg "AC-D3: zero *.bak.* files minted by the install"
else
  bad_msg "AC-D3: zero *.bak.* files minted by the install (${bak_minted} found)"
fi

run_setup "$SETUP" -y -c "$base1"
expect_rc 0 "$RUN_RC" "re-run over the now-clean destination exits 0"
case "$RUN_OUT" in
  *[Rr]emoving\ stale*) bad_msg "AC-D1: a clean re-run removes nothing" ;;
  *) ok_msg "AC-D1: a clean re-run removes nothing" ;;
esac

# ── Scenario 3 — legacy .bak sweep (AC-D4) ────────────────────────────────────

echo ""
echo "Scenario 3 — legacy .bak sweep (AC-D4):"

printf 'legacy agent backup (smoke fixture)\n' \
  > "$base1/agents/yggdrasil/$(basename "$mod_agent").bak.1700000000"
mkdir -p "$base1/commands/yggdrasil/sub"
printf 'legacy nested command backup (smoke fixture)\n' \
  > "$base1/commands/yggdrasil/sub/foo.md.bak.1700000001"
printf 'user notes, not installer-minted (smoke fixture)\n' \
  > "$base1/agents/yggdrasil/x.md.bak.mynotes"
printf 'epoch-shaped but out of provenance (smoke fixture)\n' \
  > "$base1/skills/yggdrasil/mimir/y.bak.1700000002"

run_setup "$SETUP" -y -c "$base1"
expect_rc 0 "$RUN_RC" "install with planted legacy .bak files exits 0"
expect_absent "$base1/agents/yggdrasil/$(basename "$mod_agent").bak.1700000000" \
  "AC-D4: legacy epoch .bak swept from the agents provenance tree"
expect_absent "$base1/commands/yggdrasil/sub/foo.md.bak.1700000001" \
  "AC-D4: nested legacy epoch .bak swept from the commands provenance tree"
case "$RUN_OUT" in
  *1700000000*) ok_msg "AC-D4: every swept path is printed" ;;
  *) bad_msg "AC-D4: every swept path is printed" ;;
esac
expect_present "$base1/agents/yggdrasil/x.md.bak.mynotes" \
  "AC-D4: non-epoch .bak preserved"
expect_present "$base1/skills/yggdrasil/mimir/y.bak.1700000002" \
  "AC-D4: epoch .bak outside the provenance trees preserved"

# ── Scenario 4 — --dry-run (AC-D5) ────────────────────────────────────────────

echo ""
echo "Scenario 4 — --dry-run (AC-D5):"

plant_blob f8571723c882c2ed47749d76cf8e2cfb75c6ab4c "$base1/agents/yggdrasil/eitri.md"
printf 'legacy agent backup (dry-run candidate)\n' \
  > "$base1/agents/yggdrasil/$(basename "$mod_agent").bak.1700000099"
dry_bak="$base1/agents/yggdrasil/$(basename "$mod_agent").bak.1700000099"
snapshot="$tmp/dry-run-snapshot"
cp -R "$base1" "$snapshot"

run_setup "$SETUP" -y --dry-run -c "$base1"
expect_rc 0 "$RUN_RC" "AC-D5: --dry-run accepted, exits 0"
case "$RUN_OUT" in
  *eitri.md*) ok_msg "AC-D5: the reconcile candidate is listed" ;;
  *) bad_msg "AC-D5: the reconcile candidate is listed" ;;
esac
case "$RUN_OUT" in
  *1700000099*) ok_msg "AC-D5: the sweep candidate is listed" ;;
  *) bad_msg "AC-D5: the sweep candidate is listed" ;;
esac
expect_present "$base1/agents/yggdrasil/eitri.md" \
  "AC-D5: --dry-run deletes nothing"
expect_present "$dry_bak" \
  "AC-D5: --dry-run sweeps nothing"
if diff -r "$base1" "$snapshot" >/dev/null 2>&1; then
  ok_msg "AC-D5: --dry-run writes nothing"
else
  bad_msg "AC-D5: --dry-run writes nothing"
fi
rm -rf "$snapshot"

# ── Scenario 5 — fallback: payload without .git (AC-D2, D9) ───────────────────

echo ""
echo "Scenario 5 — fallback: payload without usable history, no .git (AC-D2, D9):"

nogit="$tmp/nogit"
mkdir -p "$nogit"
cp -R "$REPO_ROOT/agents" "$REPO_ROOT/skills" "$REPO_ROOT/commands" "$REPO_ROOT/config-home" "$nogit/"
cp "$REPO_ROOT/setup.sh" "$nogit/setup.sh"

base2="$tmp/base2"
mkdir -p "$base2/agents/yggdrasil" "$base2/commands/yggdrasil" \
  "$base2/skills/yggdrasil/engineering/brokk-tdd-commit" \
  "$base2/skills/yggdrasil/mimir/mimir-smoke-user-skill" "$base2/yggdrasil"
plant_blob f8571723c882c2ed47749d76cf8e2cfb75c6ab4c "$base2/agents/yggdrasil/eitri.md"
printf 'user-authored command (smoke fixture)\n' > "$base2/commands/yggdrasil/user-own-cmd.md"
cp "$REPO_ROOT/skills/tdd/brokk-tdd-commit/SKILL.md" \
  "$base2/skills/yggdrasil/engineering/brokk-tdd-commit/SKILL.md"
cat > "$base2/skills/yggdrasil/mimir/mimir-smoke-user-skill/SKILL.md" <<'EOF'
---
name: mimir-smoke-user-skill
description: user-authored smoke fixture skill, never shipped upstream
---

# User-authored fixture
EOF
printf 'user grants (smoke fixture)\n' > "$base2/yggdrasil/custom-capabilities.yaml"

run_setup "$nogit/setup.sh" -y -c "$base2"
expect_rc 0 "$RUN_RC" "fallback install (no .git) exits 0"
expect_absent "$base2/agents/yggdrasil/eitri.md" \
  "AC-D2: fallback live-check removes the stale agents file"
expect_absent "$base2/commands/yggdrasil/user-own-cmd.md" \
  "AC-D2: fallback live-check removes non-shipped commands files"
expect_present "$base2/skills/yggdrasil/engineering/brokk-tdd-commit/SKILL.md" \
  "AC-D2/D9: fallback keeps skills add-only (untouched historical skill kept)"
expect_present "$base2/skills/yggdrasil/mimir/mimir-smoke-user-skill/SKILL.md" \
  "AC-D2/D9: fallback keeps the user-added skill"
if grep -q 'user grants (smoke fixture)' "$base2/yggdrasil/custom-capabilities.yaml"; then
  ok_msg "AC-D9: custom-capabilities.yaml preserved in fallback"
else
  bad_msg "AC-D9: custom-capabilities.yaml preserved in fallback"
fi
case "$RUN_OUT" in
  *[Cc]lone*) ok_msg "AC-D2: fallback prints the full-clone limitation notice" ;;
  *) bad_msg "AC-D2: fallback prints the full-clone limitation notice" ;;
esac

# ── Scenario 6 — fallback: shallow clone (AC-D2, D9) ─────────────────────────

echo ""
echo "Scenario 6 — fallback: shallow clone (AC-D2, D9):"

shallow="$tmp/shallow"
# file:// forces the transport: a plain local-path clone ignores --depth and
# produces a full (non-shallow) clone, which would not exercise the fallback.
git clone --quiet --depth 1 --no-hardlinks "file://$REPO_ROOT" "$shallow"
# The clone contains HEAD's committed tree; copy the working tree over it so
# the test always exercises the files under review, not the last commit.
cp -R "$REPO_ROOT/agents/." "$shallow/agents/"
cp -R "$REPO_ROOT/skills/." "$shallow/skills/"
cp -R "$REPO_ROOT/commands/." "$shallow/commands/"
cp -R "$REPO_ROOT/config-home/." "$shallow/config-home/"
cp "$REPO_ROOT/setup.sh" "$shallow/setup.sh"

base3="$tmp/base3"
mkdir -p "$base3/agents/yggdrasil" "$base3/skills/yggdrasil/engineering/brokk-tdd-commit"
plant_blob f8571723c882c2ed47749d76cf8e2cfb75c6ab4c "$base3/agents/yggdrasil/eitri.md"
cp "$REPO_ROOT/skills/tdd/brokk-tdd-commit/SKILL.md" \
  "$base3/skills/yggdrasil/engineering/brokk-tdd-commit/SKILL.md"

run_setup "$shallow/setup.sh" -y -c "$base3"
expect_rc 0 "$RUN_RC" "fallback install (shallow clone) exits 0"
expect_absent "$base3/agents/yggdrasil/eitri.md" \
  "AC-D2: shallow-clone fallback removes the stale agents file"
expect_present "$base3/skills/yggdrasil/engineering/brokk-tdd-commit/SKILL.md" \
  "AC-D2/D9: shallow-clone fallback keeps skills add-only"
case "$RUN_OUT" in
  *[Cc]lone*) ok_msg "AC-D2: shallow-clone fallback prints the full-clone limitation notice" ;;
  *) bad_msg "AC-D2: shallow-clone fallback prints the full-clone limitation notice" ;;
esac

# ── Scenario 7 — promises rewritten, retired code absent (AC-D6, D7) ─────────

echo ""
echo "Scenario 7 — promises rewritten, retired code absent (AC-D6, D7):"

# Flatten newlines so assertions match across the usage text's line wraps.
help_out=$(HOME="$home" bash "$SETUP" -h </dev/null 2>&1)
help_flat=$(printf '%s\n' "$help_out" | tr '\n' ' ')
case "$help_out" in
  *--dry-run*) ok_msg "AC-D5/D7: usage documents --dry-run" ;;
  *) bad_msg "AC-D5/D7: usage documents --dry-run" ;;
esac
case "$help_flat" in
  *NOT\ deleted*) bad_msg "AC-D7: usage no longer promises files are NOT deleted" ;;
  *) ok_msg "AC-D7: usage no longer promises files are NOT deleted" ;;
esac
case "$help_out" in
  *[Ss]tale*) ok_msg "AC-D7: usage states stale-file removal" ;;
  *) bad_msg "AC-D7: usage states stale-file removal" ;;
esac

for pattern in 'Nothing is deleted' 'are NOT deleted' 'STALE_SKILL_DIRS' 'backup_differing'; do
  if grep -qF "$pattern" "$SETUP"; then
    bad_msg "AC-D6/D7: setup.sh no longer contains '${pattern}'"
  else
    ok_msg "AC-D6/D7: setup.sh no longer contains '${pattern}'"
  fi
done

if grep -qi 'nothing deleted' "$REPO_ROOT/README.md"; then
  bad_msg "AC-D7: README.md no longer promises 'nothing deleted'"
else
  ok_msg "AC-D7: README.md no longer promises 'nothing deleted'"
fi
install_section=$(awk '/^## Installation/{f=1;next} /^## /{f=0} f' "$REPO_ROOT/README.md")
case "$install_section" in
  *[Ss]tale*) ok_msg "AC-D7: README installation section states stale-file removal" ;;
  *) bad_msg "AC-D7: README installation section states stale-file removal" ;;
esac
if grep -qi 'nothing deleted' "$REPO_ROOT/scripts/README.md"; then
  bad_msg "AC-D7: scripts/README.md must not promise 'nothing deleted'"
else
  ok_msg "AC-D7: scripts/README.md must not promise 'nothing deleted'"
fi

# ── Summary ──────────────────────────────────────────────────────────────────

echo ""
if [ "$failures" -eq 0 ]; then
  echo "✓ All setup.sh installer assertions passed."
  exit 0
fi
echo "✗ $failures assertion(s) failed."
exit 1
