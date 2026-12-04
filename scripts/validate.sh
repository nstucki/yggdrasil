#!/usr/bin/env bash
#
# validate.sh — Read-only structural validator for the Yggdrasil project.
#
# This script performs twelve structural checks against the agent, skill, and
# command definitions and reports a per-check summary plus a final PASS/FAIL verdict.
#
#   1. Frontmatter parse check — every agents/*.md and skills/**/SKILL.md has a
#      well-formed YAML frontmatter block (--- ... ---). Agents are opencode
#      v2-native: they must contain `description`, an explicit `mode` (the v1
#      default was `all`, the v2 default is `primary` — explicitness guards
#      both), and a non-empty `permissions` rule array, and they must NOT
#      contain any deprecated v1 key (`name`, `temperature`, `permission`,
#      `tools`, `disable`, `maxSteps`, `top_p`) — v2 reads a file that mixes
#      formats as v2-native and silently drops the v1 fields. Odin agents'
#      `subagent`-action rules must reference namespaced agent IDs (resource
#      `yggdrasil/…`, or the wildcard `*` for the deny-all rule). Skills keep
#      the v1-compatible requirement of both `name` and `description` (in v2
#      the skill `name` is a display label and the ID equals the directory
#      slug).
#   2. Required skill sections — every SKILL.md contains the 5 required section
#      headers in the correct order.
#   3. Slug / name-field match — each skill's `name:` frontmatter value equals
#      its containing directory (the skill slug).
#   4. Agent freshness — the three Odin agent files (odin-autonomous,
#      odin-guided, odin-interactive) and the five subagent files (bragi,
#      brokk, heimdall, kvasir, mimir) are regenerated from their templates
#      via scripts/generate-odin-agents.sh and scripts/generate-subagents.sh
#      into a temp directory, then diffed byte-for-byte against the committed
#      files in agents/. Any drift fails — whether from hand-editing a
#      generated file or from editing a template without regenerating.
#   5. Subagent isolation — subagent prompts (agents/<name>.md for mimir,
#      brokk, heimdall, kvasir, bragi) and their skills (matched by slug prefix
#      anywhere under skills/) must not reference any other agent by name
#      (case-insensitive, word-boundary match). Self-references are allowed;
#      Odin's files and skills are exempt from this scan.
#   6. Skill description namelessness + repo scaffold emptiness — every skills/**/SKILL.md's
#      `description:` frontmatter field must not leak any agent name (odin, mimir, brokk,
#      heimdall, kvasir, bragi — case-insensitive, whole-word match). Also verifies the
#      repo's config-home/custom-capabilities.yaml and skills/shared/ remain empty (no custom tool
#      grants or generated files in the repo).
#   7. Invariant markers, verdict-block grammar, forbidden grammar — a
#      curated list of distinctive strings (invariant markers) must appear
#      in agents/odin-autonomous.md to guard invariant orchestration rules
#      against accidental drops during template edits; the fenced
#      `yggdrasil-verdict` block grammar must appear in the Heimdall
#      workflow template (its single definition site, ADR-0004); and the
#      forbidden internal-verdict grammar literals — read at run time from
#      scripts/forbidden-grammar.list, their single source (ADR-0005) —
#      must stay absent from the generator sources, the generated agents,
#      and every skill file. A missing, unreadable, or empty source file
#      is itself a validation failure.
#   8. Command file validation — every commands/*.md has required frontmatter
#      (`description`), an `agent` field pinned to exactly
#      `yggdrasil/odin-interactive` (the v2 path-derived ID of the installed
#      agents/yggdrasil/odin-interactive.md — commands always target the
#      interactive orchestrator), `subagent: false` (force the current
#      session), no deprecated `subtask` key (clean cutover), and a non-empty
#      template body.
#   9. Mandatory-skill isolation from optional skills — no .md file under a
#      mandatory feature directory (research/, memories/, deliberation/,
#      engineering/, architecture/, tdd/) may reference the slug of a skill that
#      ships only with an optional agent bundle (skills/<agent>/), so mandatory
#      skills keep working on a mandatory-only install. Both slug lists are
#      derived at check time.
#  10. No license texts under skills/ — no entry matching LICENSE*
#      (case-insensitive) may exist anywhere in the skills/ tree, because
#      setup.sh copies that tree wholesale into the user's config home, which
#      would install licensing/legal files onto every machine. Third-party
#      license texts belong in the repo-root LICENSES/ directory, which
#      setup.sh never copies.
#  11. Odin permission property — the Odin preamble's permissions block must
#      keep its deny-all first rule, and no file-action
#      (read/edit/glob/grep/write) rule with effect allow or ask may appear
#      in the preamble template or in any generated Odin file: the
#      orchestrator holds no file tools by design. Any such rule — allow or
#      ask, any resource — fails, so the empty file-tool surface cannot
#      silently reappear or widen. Asserted structurally against the
#      preamble template (the single source of all three generated Odin
#      files) and against the generated files themselves; no second
#      hand-synced copy of the array.
#  12. Memory entry-schema divergence guard — the memory entry schema exists
#      twice inside skills/memories/brokk-memory-curation/SKILL.md: the
#      operative frontmatter schema (§ Entry Frontmatter Schema) and the copy
#      embedded in the README canonical template (§ README.md Canonical
#      Template) that every project's .yggdrasil-memory/README.md is generated
#      from. Both homes are structurally required, so the sync between them is
#      validation-guarded: the skill must hold exactly two ```yaml fenced
#      blocks (these copies, nothing else), and a missing or extra block, an
#      unterminated fence, or any difference between the two copies fails. A
#      schema change still edits two copies; the guard turns a forgotten
#      second edit into a validation failure instead of silent drift.
#
# GUARANTEE: This script is strictly READ-ONLY. It never creates, modifies, or
# deletes any project file, and performs no git write operations. It only reads
# and reports.
#
# Portability: targets both macOS bash 3.2 and modern bash. It intentionally
# avoids bash-4-only features (associative arrays, `mapfile`, `${var,,}`, etc.).
#
# Exit code: 0 if every check passes, non-zero if any check fails (CI gate).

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
# The repository root is the parent of scripts/.
REPO_ROOT=$(cd -P "$SCRIPT_DIR/.." >/dev/null 2>&1 && pwd)

AGENTS_DIR="$REPO_ROOT/agents"
SKILLS_DIR="$REPO_ROOT/skills"

# ---------------------------------------------------------------------------
# Output helpers. Use color only when stdout is a TTY; otherwise emit plain
# text so piped/redirected output contains no raw escape codes.
# ---------------------------------------------------------------------------
if [ -t 1 ]; then
  C_RESET=$'\033[0m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
  C_BOLD=$'\033[1m'
else
  C_RESET=""
  C_RED=""
  C_GREEN=""
  C_YELLOW=""
  C_BLUE=""
  C_BOLD=""
fi

heading()  { printf '%s\n' "${C_BOLD}${C_BLUE}==> $*${C_RESET}"; }
pass_msg() { printf '%s\n' "  ${C_GREEN}PASS${C_RESET} $*"; }
fail_msg() { printf '%s\n' "  ${C_RED}FAIL${C_RESET} $*"; }
warn_msg() { printf '%s\n' "  ${C_YELLOW}WARN${C_RESET} $*"; }
info_msg() { printf '%s\n' "  $*"; }

# Print a path relative to the repo root for tidy output; fall back to abs path.
rel() {
  case "$1" in
    "$REPO_ROOT"/*) printf '%s' "${1#$REPO_ROOT/}" ;;
    *) printf '%s' "$1" ;;
  esac
}

# Lowercase $1 — used for the case-insensitive permission-field comparisons
# in Check 11 (action and effect names; resources stay case-sensitive because
# glob matching is).
lower_case() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]'
}

# Extract the value of permission-rule field $2 (e.g. 'action') from rule
# line $1. The repo's single-line rule form quotes wildcard and glob values
# ("*", "yggdrasil/bragi") but not bare identifiers
# (skill, subagent) — both are accepted. Prints empty when the line does not
# carry the field in the expected form.
perm_field() {
  printf '%s\n' "$1" | sed -n "s/.*$2:[[:space:]]*\"\{0,1\}\([^\",}]*\).*/\1/p"
}

# ---------------------------------------------------------------------------
# Fix-hint helpers. Every failure message ends with a hint naming the file to
# edit and the command to run afterwards, so a contributor who fails any
# check learns the fix from the failure itself. Two source families:
#   * generated agent files (agents/*.md) — never edited directly; the
#     matching generator source is, then the generator is re-run;
#   * hand-authored sources (skills/, commands/, configs) — edited in place,
#     then this validator is re-run.
# ---------------------------------------------------------------------------
HINT_RERUN='(fix: edit the named file; then re-run: bash scripts/validate.sh)'

# Fix-hint for a failure on a generated agent file.
#   $1 = 'frontmatter' (the defect sits in the agent's template head) or
#        'body'       (the defect may sit in any generator source)
#   $2 = the agent file's basename, e.g. 'odin-interactive.md' or 'mimir.md'
hint_agent() {
  local kind="$1" base="$2" src gen
  case "$base" in
    odin-*.md)
      gen='scripts/generate-odin-agents.sh'
      case "$kind" in
        frontmatter) src='scripts/odin-generator/preamble.template.md' ;;
        *)           src='the matching source under scripts/odin-generator/' ;;
      esac
      ;;
    *)
      gen='scripts/generate-subagents.sh'
      case "$kind" in
        frontmatter) src="scripts/subagent-generator/${base%.md}.template.md" ;;
        *)           src='the matching source under scripts/subagent-generator/' ;;
      esac
      ;;
  esac
  printf '(fix: edit %s — never agents/%s directly; then run: %s)' "$src" "$base" "$gen"
}

# ---------------------------------------------------------------------------
# Global failure counters (one per check) and a running total.
# ---------------------------------------------------------------------------
FAIL_FRONTMATTER=0
FAIL_SECTIONS=0
FAIL_SLUG=0
FAIL_ODIN_FRESHNESS=0
FAIL_ISOLATION=0
FAIL_CAPABILITIES=0
FAIL_PARITY_MARKERS=0

# The 5 required skill section headers, in their mandated order.
# Kept as a newline-delimited string to avoid array-portability concerns.
REQUIRED_SECTIONS='Purpose
When to Use
Workflow
Quality Criteria
Anti-Patterns'

# ---------------------------------------------------------------------------
# Helper: extract the frontmatter block (content between the first two `---`
# delimiter lines). Prints nothing and returns non-zero if the block is
# malformed (missing opening or closing delimiter).
# ---------------------------------------------------------------------------
extract_frontmatter() {
  local file="$1"
  awk '
    NR == 1 {
      if ($0 != "---") { exit 2 }   # must open with --- on line 1
      opened = 1
      next
    }
    opened && $0 == "---" {          # closing delimiter
      closed = 1
      exit 0
    }
    opened { print }                 # frontmatter body lines
    END {
      if (!closed) { exit 3 }        # never found a closing ---
    }
  ' "$file"
}

# Helper: read the value of a top-level frontmatter key. Only considers
# non-indented `key: value` lines so nested YAML (e.g. agent permission blocks)
# is ignored. Prints the trimmed value; empty if the key is absent.
frontmatter_value() {
  local file="$1" key="$2"
  extract_frontmatter "$file" 2>/dev/null | awk -v k="$key" '
    # Match a non-indented key at column 1, e.g. "name: foo".
    $0 ~ ("^" k ":") {
      sub("^" k ":[[:space:]]*", "")
      # Strip surrounding single/double quotes if present.
      gsub(/^["'\'']|["'\'']$/, "")
      # Trim trailing whitespace.
      sub(/[[:space:]]+$/, "")
      print
      exit
    }
  '
}

# Helper: does the frontmatter contain a given top-level key?
frontmatter_has_key() {
  local file="$1" key="$2"
  extract_frontmatter "$file" 2>/dev/null \
    | grep -Eq "^${key}:" && return 0
  return 1
}

# ---------------------------------------------------------------------------
# CHECK 1 — Frontmatter parse check.
# ---------------------------------------------------------------------------
check_frontmatter() {
  heading "Check 1: Frontmatter parse (agents + skills)"

  local file

  # Agents (opencode v2-native): require `description`, an explicit `mode`,
  # and a non-empty `permissions` rule array; forbid every deprecated v1 key
  # (regression tripwire — v2 silently drops v1 fields from mixed files).
  for file in "$AGENTS_DIR"/*.md; do
    [ -e "$file" ] || continue
    if ! extract_frontmatter "$file" >/dev/null 2>&1; then
      fail_msg "$(rel "$file"): malformed frontmatter (missing opening/closing '---') $(hint_agent frontmatter "$(basename "$file")")"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
      continue
    fi
    if ! frontmatter_has_key "$file" "description"; then
      fail_msg "$(rel "$file"): frontmatter missing required key 'description' $(hint_agent frontmatter "$(basename "$file")")"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
    fi
    local v1key
    for v1key in name temperature permission tools disable maxSteps top_p; do
      if frontmatter_has_key "$file" "$v1key"; then
        fail_msg "$(rel "$file"): frontmatter contains deprecated v1 key '$v1key' (v2 reads mixed files as v2-native and silently drops v1 fields) $(hint_agent frontmatter "$(basename "$file")")"
        FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
      fi
    done
    if ! frontmatter_has_key "$file" "permissions"; then
      fail_msg "$(rel "$file"): frontmatter missing required key 'permissions' (v2 rule array) $(hint_agent frontmatter "$(basename "$file")")"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
    elif ! extract_frontmatter "$file" 2>/dev/null | grep -Eq '^[[:space:]]*-.*action[[:space:]]*:'; then
      fail_msg "$(rel "$file"): 'permissions' is not a non-empty rule array (no 'action:' rule found) $(hint_agent frontmatter "$(basename "$file")")"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
    fi
    if ! frontmatter_has_key "$file" "mode"; then
      fail_msg "$(rel "$file"): frontmatter missing explicit 'mode' (v1 defaulted to 'all'; v2 defaults to 'primary') $(hint_agent frontmatter "$(basename "$file")")"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
    fi
  done

  # Odin-only identity tripwire: every `subagent`-action rule in the Odin
  # agent files must target a namespaced v2 agent ID. The installed layout is
  # agents/yggdrasil/<slug>.md, so IDs are `yggdrasil/<slug>`; a flat resource
  # (e.g. `bragi`) matches nothing and the dispatch silently dangles. The
  # wildcard `*` is allowed only where it belongs — the deny-all rule.
  local rulelines ruleline
  for file in "$AGENTS_DIR"/odin-*.md; do
    [ -e "$file" ] || continue
    rulelines=$(extract_frontmatter "$file" 2>/dev/null | grep -E 'action[[:space:]]*:[[:space:]]*subagent' || true)
    if [ -n "$rulelines" ]; then
      while IFS= read -r ruleline; do
        case "$ruleline" in
          *'resource: "*'*)
            # Wildcard (the deny-all rule) — allowed.
            ;;
          *'resource: "yggdrasil/'*)
            # Namespaced specialist ID — allowed.
            ;;
          *)
            fail_msg "$(rel "$file"): subagent rule does not reference a namespaced agent ID: $ruleline $(hint_agent frontmatter "$(basename "$file")")"
            FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
            ;;
        esac
      done <<< "$rulelines"
    fi
  done

  # Skills: require a well-formed block containing `name` and `description`.
  while IFS= read -r -d '' file; do
    if ! extract_frontmatter "$file" >/dev/null 2>&1; then
      fail_msg "$(rel "$file"): malformed frontmatter (missing opening/closing '---') $HINT_RERUN"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
      continue
    fi
    if ! frontmatter_has_key "$file" "name"; then
      fail_msg "$(rel "$file"): frontmatter missing required key 'name' $HINT_RERUN"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
    fi
    if ! frontmatter_has_key "$file" "description"; then
      fail_msg "$(rel "$file"): frontmatter missing required key 'description' $HINT_RERUN"
      FAIL_FRONTMATTER=$((FAIL_FRONTMATTER + 1))
    fi
  done < <(find "$SKILLS_DIR" -name SKILL.md -print0 | sort -z)

  if [ "$FAIL_FRONTMATTER" -eq 0 ]; then
    pass_msg "all agent and skill files have well-formed frontmatter"
  else
    info_msg "${C_RED}${FAIL_FRONTMATTER} frontmatter failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 2 — Required skill sections present and in order.
#
# We collect the sequence of "## " headers from each SKILL.md, then check that
# the 5 required headers all appear and do so in the mandated relative order.
# ---------------------------------------------------------------------------
check_sections() {
  heading "Check 2: Required skill sections present & ordered"

  local file
  while IFS= read -r -d '' file; do
    # The ordered list of level-2 headers in this file, one per line.
    # Strip the leading "## " and any trailing whitespace.
    local headers
    headers=$(grep -E '^## ' "$file" | sed -E 's/^##[[:space:]]+//; s/[[:space:]]+$//' || true)

    local missing="" out_of_order=0
    local req

    # First pass: report any missing required section.
    while IFS= read -r req; do
      [ -n "$req" ] || continue
      if ! printf '%s\n' "$headers" | grep -Fxq "$req"; then
        missing="${missing:+$missing, }$req"
      fi
    done <<EOF
$REQUIRED_SECTIONS
EOF

    # Second pass: verify order. Walk the file's headers; each time we hit a
    # required header it must not appear before one required earlier.
    # We compute the position of each required header within the file and
    # confirm the positions are strictly increasing in required order.
    if [ -z "$missing" ]; then
      local prev_pos=-1
      while IFS= read -r req; do
        [ -n "$req" ] || continue
        # Position (1-based line index within $headers) of this required header.
        local pos
        pos=$(printf '%s\n' "$headers" | grep -Fxn "$req" | head -1 | cut -d: -f1)
        if [ -n "$pos" ] && [ "$pos" -le "$prev_pos" ]; then
          out_of_order=1
        fi
        prev_pos="$pos"
      done <<EOF
$REQUIRED_SECTIONS
EOF
    fi

    if [ -n "$missing" ]; then
      fail_msg "$(rel "$file"): missing section(s): $missing $HINT_RERUN"
      FAIL_SECTIONS=$((FAIL_SECTIONS + 1))
    elif [ "$out_of_order" -eq 1 ]; then
      fail_msg "$(rel "$file"): required sections present but out of order $HINT_RERUN"
      info_msg "    expected order: Purpose, When to Use, Workflow, Quality Criteria, Anti-Patterns"
      info_msg "    found order:    $(printf '%s' "$headers" | tr '\n' '|' | sed 's/|/, /g; s/, $//')"
      FAIL_SECTIONS=$((FAIL_SECTIONS + 1))
    fi
  done < <(find "$SKILLS_DIR" -name SKILL.md -print0 | sort -z)

  if [ "$FAIL_SECTIONS" -eq 0 ]; then
    pass_msg "all skills contain the 5 required sections in the correct order"
  else
    info_msg "${C_RED}${FAIL_SECTIONS} section failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 3 — Slug / name-field match.
# The `name:` frontmatter value must equal the containing directory slug.
# ---------------------------------------------------------------------------
check_slug_match() {
  heading "Check 3: Skill name-field matches directory slug"

  local file slug name
  while IFS= read -r -d '' file; do
    slug=$(basename "$(dirname "$file")")
    name=$(frontmatter_value "$file" "name")
    if [ -z "$name" ]; then
      fail_msg "$(rel "$file"): could not read 'name' from frontmatter $HINT_RERUN"
      FAIL_SLUG=$((FAIL_SLUG + 1))
    elif [ "$name" != "$slug" ]; then
      fail_msg "$(rel "$file"): name '$name' != directory slug '$slug' $HINT_RERUN"
      FAIL_SLUG=$((FAIL_SLUG + 1))
    fi
  done < <(find "$SKILLS_DIR" -name SKILL.md -print0 | sort -z)

  if [ "$FAIL_SLUG" -eq 0 ]; then
    pass_msg "every skill's name field matches its directory slug"
  else
    info_msg "${C_RED}${FAIL_SLUG} slug mismatch(es)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 4 — Agent freshness (Odin + subagents).
#
# The three Odin agent files are generated from templates in scripts/odin-generator/
# by scripts/generate-odin-agents.sh. The five subagent files are generated from
# templates in scripts/subagent-generator/ by scripts/generate-subagents.sh.
# This check regenerates all eight files and verifies they match the committed
# versions byte-for-byte. Any drift — whether from hand-editing a generated file
# or failing to regenerate after editing the source — is caught.
# ---------------------------------------------------------------------------
ODIN_FILES='odin-autonomous.md odin-guided.md odin-interactive.md'
ODIN_GENERATOR="$REPO_ROOT/scripts/generate-odin-agents.sh"
SUBAGENT_GENERATOR="$REPO_ROOT/scripts/generate-subagents.sh"
SUBAGENT_NAMES='bragi brokk heimdall kvasir mimir'

check_agent_freshness() {
  heading "Check 4: Agent freshness (regenerate and diff)"

  # Verify generator exists
  if [ ! -f "$ODIN_GENERATOR" ]; then
    fail_msg "Odin generator not found: $ODIN_GENERATOR (fix: restore scripts/generate-odin-agents.sh from git — a missing generator is a broken checkout, not a template problem)"
    FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
    return
  fi

  # Create temp directory for regenerated files
  local tmp
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' RETURN

  # Regenerate all three files
  local mode
  for mode in autonomous guided interactive; do
    if ! "$ODIN_GENERATOR" --mode "$mode" --print > "$tmp/odin-$mode.md" 2>/dev/null; then
      fail_msg "agents/odin-$mode.md: generator failed (fix: run scripts/generate-odin-agents.sh directly to see its error, then fix the template or fragment it names; re-run: bash scripts/validate.sh)"
      FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
      continue
    fi
  done

  # Compare each file against committed version
  local f
  for f in $ODIN_FILES; do
    local committed="$AGENTS_DIR/$f"
    local generated="$tmp/$f"

    if [ ! -f "$committed" ]; then
      fail_msg "agents/$f: file not found (fix: restore the file from git, or regenerate with: scripts/generate-odin-agents.sh)"
      FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
      continue
    fi

    if ! diff -q "$committed" "$generated" >/dev/null 2>&1; then
      fail_msg "agents/$f: stale $(hint_agent body "$f")"
      FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
    fi
  done

  # --- Subagent freshness ---
  if [ ! -f "$SUBAGENT_GENERATOR" ]; then
    fail_msg "subagent generator not found: $SUBAGENT_GENERATOR (fix: restore scripts/generate-subagents.sh from git — a missing generator is a broken checkout, not a template problem)"
    FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
  else
    local subagent
    for subagent in $SUBAGENT_NAMES; do
      local f="$subagent.md"
      local committed="$AGENTS_DIR/$f"
      local generated="$tmp/$f"

      if ! "$SUBAGENT_GENERATOR" --agent "$subagent" --print > "$generated" 2>/dev/null; then
        fail_msg "agents/$f: subagent generator failed (fix: run scripts/generate-subagents.sh directly to see its error, then fix the template or fragment it names; re-run: bash scripts/validate.sh)"
        FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
        continue
      fi

      if [ ! -f "$committed" ]; then
        fail_msg "agents/$f: file not found (fix: restore the file from git, or regenerate with: scripts/generate-subagents.sh)"
        FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
        continue
      fi

      if ! diff -q "$committed" "$generated" >/dev/null 2>&1; then
        fail_msg "agents/$f: stale $(hint_agent body "$f")"
        FAIL_ODIN_FRESHNESS=$((FAIL_ODIN_FRESHNESS + 1))
      fi
    done
  fi

  if [ "$FAIL_ODIN_FRESHNESS" -eq 0 ]; then
    pass_msg "all 3 Odin agents and 5 subagents match regenerated output (byte-identical)"
  else
    info_msg "${C_RED}${FAIL_ODIN_FRESHNESS} freshness failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 5 — Subagent isolation.
#
# Subagents do not know about each other: each subagent's prompt
# (agents/<name>.md) and each subagent-owned skill must not mention any OTHER
# agent by name. Skill ownership is derived from the skill slug's <agent>-
# prefix (frontmatter name == directory slug, enforced by Check 3), NOT from
# the directory layout — so mandatory skills in the feature directories
# (research/, memories/, deliberation/, engineering/, architecture/, tdd/) are
# scanned identically to optional skills under skills/<agent>/. A skill's
# owner therefore changes with a slug rename, not with a directory move.
# Matching is case-insensitive with word boundaries (grep -iw), so
# word-internal occurrences such as "encoding" or "Hardcoding" do not falsely
# match "odin". Self-references are allowed.
# odin-* skills are exempt (the orchestrator knows the full pantheon);
# non-agent slugs (e.g. shared skills) are not scanned.
# ---------------------------------------------------------------------------
SUBAGENT_NAMES='mimir brokk heimdall kvasir bragi'
ALL_AGENT_NAMES='odin mimir brokk heimdall kvasir bragi'

# Scan one file owned by agent $2 for references to any other agent name.
scan_isolation() {
  local file="$1" agent="$2" other hit hint
  case "$file" in
    "$AGENTS_DIR"/*.md) hint=$(hint_agent body "$(basename "$file")") ;;
    *) hint="$HINT_RERUN" ;;
  esac
  for other in $ALL_AGENT_NAMES; do
    [ "$other" = "$agent" ] && continue
    while IFS= read -r hit; do
      [ -n "$hit" ] || continue
      fail_msg "$(rel "$file"): line ${hit%%:*}: references other agent '$other' $hint"
      FAIL_ISOLATION=$((FAIL_ISOLATION + 1))
    done <<EOF
$(grep -iwn "$other" "$file" 2>/dev/null || true)
EOF
  done
}

check_isolation() {
  heading "Check 5: Subagent isolation (no cross-agent references)"

  local agent file slug owner

  # Subagent prompt files.
  for agent in $SUBAGENT_NAMES; do
    file="$AGENTS_DIR/$agent.md"
    [ -f "$file" ] || continue
    scan_isolation "$file" "$agent"
  done

  # Skill files — owner derived from the slug prefix (layout-independent).
  while IFS= read -r -d '' file; do
    slug=$(basename "$(dirname "$file")")
    owner="${slug%%-*}"
    case "$owner" in
      odin) continue ;;
      mimir|brokk|heimdall|kvasir|bragi) scan_isolation "$file" "$owner" ;;
      *) continue ;;
    esac
  done < <(find "$SKILLS_DIR" -name SKILL.md -print0 | sort -z)

  if [ "$FAIL_ISOLATION" -eq 0 ]; then
    pass_msg "no subagent prompt or skill references another agent by name"
  else
    info_msg "${C_RED}${FAIL_ISOLATION} isolation violation(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 6 — Skill description namelessness (6b) + repo scaffold emptiness (6c).
# ---------------------------------------------------------------------------
check_capabilities() {
  heading "Check 6: Skill description namelessness + repo scaffold emptiness"

  # Check 6b: Lint — scan every skill's description frontmatter field for agent-name
  # leaks (no agent names should appear in descriptions, as these appear in the
  # dynamically-generated capability-inventory skill).
  local name_leaks=0
  while IFS= read -r -d '' skill_file; do
    local description
    description=$(frontmatter_value "$skill_file" "description" 2>/dev/null || true)
    if [ -z "$description" ]; then
      continue
    fi
    
    local line_num=0
    while IFS= read -r line || [ -n "$line" ]; do
      line_num=$((line_num + 1))
      
      # Check for agent names (case-insensitive, whole-word) in the description.
      for agent in odin mimir brokk heimdall kvasir bragi; do
        if echo "$line" | grep -iqw "$agent"; then
          fail_msg "$(rel "$skill_file"): description contains agent name '$agent' (must be agent-neutral) $HINT_RERUN"
          name_leaks=$((name_leaks + 1))
        fi
      done
    done <<< "$description"
  done < <(find "$SKILLS_DIR" -name "SKILL.md" -print0 | sort -z)
  
  if [ "$name_leaks" -gt 0 ]; then
    FAIL_CAPABILITIES=$((FAIL_CAPABILITIES + 1))
  fi
  
  # Check 6c: Scaffold emptiness — the repo's config-home/custom-capabilities.yaml must be
  # empty (no real custom tool grants). This prevents accidentally committing
  # user-specific custom capabilities into the shared framework. Real custom
  # grants live in the INSTALLED copy ($CONFIG_BASE/yggdrasil/custom-capabilities.yaml).
  local custom_caps_file="$REPO_ROOT/config-home/custom-capabilities.yaml"
  if [ -f "$custom_caps_file" ]; then
    # Check if any non-comment, non-empty lines exist under custom_capabilities:.
    # Look for "  - name:" entries (the start of a custom capability list item).
    if grep -q "^  - name:" "$custom_caps_file"; then
      fail_msg "$(rel "$custom_caps_file"): repo scaffold must remain empty (no custom entries)"
      fail_msg "  Custom tool grants belong in the installed copy: \$CONFIG_BASE/yggdrasil/custom-capabilities.yaml (fix: remove the custom entries from the named file; then re-run: bash scripts/validate.sh)"
      FAIL_CAPABILITIES=$((FAIL_CAPABILITIES + 1))
    fi
  fi
  
  # Check 6d: skills/shared/ must remain empty in the repo. Generated files like
  # capability-inventory belong in the installed copy only ($CONFIG_BASE/skills/yggdrasil/shared/).
  # The repo's skills/shared/ directory should contain no SKILL.md files.
  # `|| true` keeps this exit-status neutral under `set -euo pipefail`: the
  # directory is absent in a clean checkout, so `find` exits non-zero and
  # pipefail would otherwise abort the script. `wc -l` still reports 0.
  local shared_skills_count
  shared_skills_count=$(find "$SKILLS_DIR/shared" -name "SKILL.md" 2>/dev/null | wc -l || true)
  if [ "$shared_skills_count" -gt 0 ]; then
    fail_msg "$(rel "$SKILLS_DIR/shared"): must remain empty (no generated skills in repo)"
    fail_msg "  Generated files like capability-inventory belong in the installed copy: \$CONFIG_BASE/skills/yggdrasil/shared/ (fix: delete the generated files from the named directory; then re-run: bash scripts/validate.sh)"
    FAIL_CAPABILITIES=$((FAIL_CAPABILITIES + 1))
  fi
  
  if [ "$FAIL_CAPABILITIES" -eq 0 ]; then
    pass_msg "skill descriptions are nameless; repo scaffold is empty"
  else
    info_msg "${C_RED}${FAIL_CAPABILITIES} capability issue(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 7 — Invariant markers, verdict-block grammar, forbidden grammar.
#
# Verifies that a curated list of distinctive, fixed strings (invariant markers)
# appear in agents/odin-autonomous.md (the other two Odin files are covered
# transitively by check 4). These markers guard invariant orchestration rules
# against accidental drops during template edits — the generated file is
# byte-identical to the source template, so a missing marker indicates the
# template's rule wording changed without a corresponding marker-list update.
#
# The check also pins the fenced `yggdrasil-verdict` block grammar in the
# Heimdall workflow template — the block's single definition site (ADR-0004):
# every Heimdall review report opens with exactly one such block, holding one
# `Verdict:` line and one `Output:` line per reviewed output. Odin's doctrine
# names the fence tag and states the handling rules without restating the
# grammar; the markers above pin that reference in odin-autonomous.md.
#
# Finally, the check verifies the inverse: the quotable one-line
# internal-verdict grammars (Deliverable/Kvasir/workflow-check formats) were
# removed from the doctrine because they leaked into user-visible output as
# copyable templates (ADR-0025 — a decision record since removed with
# docs/architecture/; rationale restated here).
# Those literals live only in scripts/forbidden-grammar.list, their single
# source, and are read here at run time (ADR-0005): a source edit reflects
# on the next validation run with no second hand-edit, and a missing,
# unreadable, or empty source file is itself a validation failure.
# ---------------------------------------------------------------------------
check_parity_markers() {
  heading "Check 7: Invariant markers (Odin doctrine, verdict block, forbidden grammar)"

  local odin_file="$AGENTS_DIR/odin-autonomous.md"
  
  if [ ! -f "$odin_file" ]; then
    fail_msg "odin-autonomous.md not found: $odin_file (fix: restore agents/odin-autonomous.md from git, or regenerate with: scripts/generate-odin-agents.sh)"
    FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    return
  fi

  # Invariant marker list: each marker must appear (case-insensitive fixed-string
  # match) in odin-autonomous.md.
  #
  # Selection principle: markers are stable tokens (path templates, named
  # hard-rule identifiers) that are never legitimately reworded — not doctrinal
  # prose, which changes as the prompts evolve. Any deliberate edit to marked
  # content must update this list in the same commit.
  # Listed in document order of agents/odin-autonomous.md.
  local markers=(
    # Boundaries — artifact-routing discipline
    "read artifact files or paraphrase their contents"
    # Workspace / memory canonical path templates
    ".yggdrasil-workspace/<yyyymmdd>-<task-slug>-<xx>/"
    ".yggdrasil-memory/"
    # Memory trust discipline
    "leads, not ground truth"
    # Session-reuse: Final Review Gate independence
    "fresh Heimdall session"
    # Role Discipline — lexical verdict-syntax guardrail
    "never contain internal verdict syntax"
    #
    # AC-55: Given doctrine that gates every dispatch (execution protocol,
    # Deliverable Determination, the Kvasir Consultation Check, verdict
    # handling, the Communication Policy), when slimming lands, then that
    # doctrine remains in the always-loaded prompt body — none of it is
    # moved to on-demand loading.
    # Criterion text restated verbatim from the modernization task's
    # requirements document (a gitignored task Workfile, not checked into
    # this repo); US tags dropped. AC-58/AC-59 were defined but never
    # referenced and are therefore omitted.
    # Deliverable Determination — stay-list guard (AC-55): the internal
    # determination forcing function gates every task start; it stays in the
    # always-loaded body and must not become the slimming paydown source
    "forcing function, never surfaced"
    # Kvasir Consultation Check — stay-list guard (AC-55): consultation is
    # the default, the skip the exception — always-loaded dispatch-gating
    # doctrine
    "Consultation is the default"
    # Workflows — compact trigger table + skill-first load rule
    "Explicit language → invoke"
    "would split into two or more work packages"
    "load the workflow's skill before planning or dispatching anything"
    # Execution — stay-list guard (AC-55): the execution protocol's
    # dependency-order discipline and its no-assumed-outcome hard rule gate
    # every dispatch; always-loaded
    "never assume an outcome"
    # Review Mechanics — mandatory producer review, self-review ban,
    # baseline pinning, verdict grammar
    "receives a dedicated Heimdall review"
    "never itself re-reviewed"
    "Pin the review baseline"
    "PASS-WITH-NOTES"
    # Review Mechanics — verdict-block handling (ADR-0004): Odin's doctrine
    # names the fence tag (the grammar itself lives only in the Heimdall
    # workflow template — see the verdict-block pins below), re-tasks a
    # missing or malformed block instead of inferring a verdict from
    # surrounding prose, and format compliance never overrides BLOCKED
    # semantics
    "yggdrasil-verdict"
    "missing or malformed"
    "never inferred"
    "format compliance never overrides"
    # Final Review Gate — delivery hard rule, ground-truth verification,
    # leak-detection criterion
    "No Deliverable reaches the user without passing"
    "verify claims against verifiable ground truth"
    "no leaked internal-verdict syntax"
    # Failed Review Classification — its two markers (the disputed-findings
    # hard rule and the baseline-error doctrine) relocated with the doctrine
    # to skills/orchestration/odin-failed-review-classification/SKILL.md
    # (ADR-0007, decision D-2): enforced below against the skill file that
    # now holds them, and enforced absent from the always-loaded Odin body.
    # Communication Policy — no silent degradation
    "undocumented abandonment"
    # Orchestration State — the pre-existing Workfile no-read rule: the
    # content half of the state/content split, pinned so the split cannot
    # erode it
    "You never read Workfile files"
    # Orchestration State — the in-context-state section: title, the
    # never-persisted rule, plan-node vocabulary, the no-mandated-format
    # rule, and the capability-enforced role boundaries
    "## Orchestration State"
    "orchestration state"
    "never persisted as a file"
    "one entry per planned node"
    "review-gate node"
    "no schema, no fixed sections"
    "enforced by capability, not instruction"
    # Orchestration State — the dispatch-boundary status recap: the
    # practice that keeps in-context state and the execution transcript
    # aligned without any state record
    "dispatch-boundary status recap"
    "drift self-check"
    # Orchestration State — resumption after interruption: no persisted
    # state to trust, re-derivation from Workfiles and the target project,
    # the unverified-until-corroborated rule, completed-but-unconsumed
    # corroboration under the batching cap, and the lost-task_id fallback
    # as the standard path
    "no persisted state to trust"
    "Re-derive state from the Yggdrasil Workspace Workfiles"
    "unverified until corroborated"
    "completed-but-unconsumed"
    "in proportion to what the dependent Subtask is about to consume"
    'lost-`task_id` fallback'
    # Final Review Gate — the completion assertion plus its explicit
    # evidence trail, verified against actual outputs rather than trusted
    "every node closed, every gate passed"
    "evidence trail"
    "rather than trusting the assertion"
    #
    # AC-43: Given a Subtask brief that authorizes reading a peer
    # Workfile, when the authorization is written, then it names the exact
    # Workfile path, the review that passed it, and its verdict.
    # AC-44: Given a brief with sanctioned inputs, when the dispatched
    # specialist reads files in the task directory, then only the
    # sanctioned Workfiles are permitted inputs — every other file there
    # remains off-limits.
    # AC-45: Given the brief-authoring doctrine, when Odin considers
    # sanctioning a Workfile whose review has not passed or whose verdict
    # is not yet recorded, then that Workfile cannot be named as an input.
    # AC-46: Given the shipped prompts and skills after the change, when
    # name-isolation validation runs, then it still fails on any subagent
    # prompt or skill naming another agent — consumption contracts
    # introduce no agent names anywhere.
    # AC-47: Given the shipped templates, when the sanctioned-inputs
    # doctrine is removed from the Odin template, then validation fails.
    # AC-48: Given multiple homogeneous Brokk Subtask outputs, when Odin
    # plans their reviews, then one batched Heimdall review may cover them
    # with one sub-verdict per output, capped at 3 outputs per review
    # session.
    # AC-49: Given Brokk outputs that are not homogeneous, when Odin plans
    # their reviews, then each output receives a dedicated review —
    # batching does not apply.
    # AC-50: Given the written criteria for the doubled-dispatch shape
    # (one Heimdall dispatch serving as both Subtask Review and Final
    # Review Gate), when a task's shape matches the criteria, then Odin
    # applies the shape.
    # AC-51: Given a task whose shape does not match the doubled-dispatch
    # criteria, when Odin plans the reviews, then the Subtask Review and
    # the Final Review Gate remain separate dispatches.
    # AC-52: Given any completed Orchestration Task after the change, when
    # the Deliverable is assembled, then it still passes the Final Review
    # Gate before reaching the user — no batching or exemption shape
    # removes the gate.
    # Criterion text restated verbatim from the modernization task's
    # requirements document (a gitignored task Workfile, not checked into
    # this repo); US tags dropped. AC-58/AC-59 were defined but never
    # referenced and are therefore omitted.
    # Sanctioned inputs — the brief-clause consumption contract (ADR-0006):
    # a nameless clause (no agent names — Check 5 holds that line, AC-46)
    # naming exactly the permitted peer Workfiles, each with its review-gate
    # node and its passing verdict; only Workfiles whose passing review is
    # evidenced by Heimdall's review output may be named, and every other
    # file in the task directory stays off-limits (AC-43, AC-44, AC-45, AC-47)
    "Sanctioned inputs"
    "read exactly these Workfiles"
    'review gate `<node id>`, verdict'
    "off-limits"
    "authoritative source"
    # Review batching — the batchable class extends to homogeneous Brokk
    # sessions under the codified cap of 3 outputs per review session, one
    # sub-verdict per output; heterogeneous outputs are never batched
    # (AC-48, AC-49)
    "homogeneous Brokk"
    "one sub-verdict per output"
    "capped at 3"
    "never batched"
    # Doubled-dispatch shape — the written criteria: exactly one
    # implementation Subtask whose output is the entire Deliverable, with
    # no assembly step; every other shape keeps the two dispatches separate,
    # and no Deliverable ever bypasses the gate (AC-50, AC-51, AC-52)
    "serves as both Subtask Review and Final Review Gate"
    "no assembly step"
    "two dispatches separate"
    "bypasses the gate"
  )

  local marker
  for marker in "${markers[@]}"; do
    # Check odin-autonomous.md (case-insensitive, fixed-string match)
    if ! grep -iF "$marker" "$odin_file" >/dev/null 2>&1; then
      fail_msg "odin-autonomous.md: missing invariant marker: '$marker' (fix: restore the marked doctrine in scripts/odin-generator/ — most markers live in shared-body.template.md; then run: scripts/generate-odin-agents.sh. A deliberate rewording must update the marker list in scripts/validate.sh in the same commit)"
      FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    fi
  done

  #
  # AC-53: Given the total byte size of the eight generated agent files at
  # the commit where the feature branch starts (baseline value recorded in
  # the task workspace at branch point), when the same total is measured
  # at the branch tip, then it is strictly smaller.
  # AC-54: Given the mode-independent doctrine common to all three
  # generated Odin files (267 lines per file today —
  # agents/odin-interactive.md, read 2026-12-02), when the always-loaded
  # common portion is measured at the branch tip against the same
  # measurement at branch point, then it is strictly smaller.
  # AC-56: Given doctrine relocated out of the always-loaded body, when a
  # session needs it at the moment of use, then the session can load it on
  # demand and the behavior it governs is unchanged.
  # AC-57: Given doctrine that is currently restated across multiple
  # shipped locations (prompts, skills, validator markers — e.g. review
  # rules, per research §8.2), when the change lands, then each targeted
  # restatement is single-sourced or divergence-guarded — none remains
  # hand-synced in two places.
  # AC-60: Given the ten validation checks that exist today, when the
  # change lands, then all still run and pass — none is removed; the
  # suite may only extend. Every doctrine invariant added by this work
  # (ledger, verdict block, sanctioned inputs) carries a validator marker,
  # and no existing invariant loses marker coverage. Markers may relocate
  # with their doctrine when it moves to on-demand loading (decided
  # 2026-12-02): the marker count may change, but no invariant's
  # validator coverage drops.
  # Criterion text restated verbatim from the modernization task's
  # requirements document (a gitignored task Workfile, not checked into
  # this repo); US tags dropped. AC-58/AC-59 were defined but never
  # referenced and are therefore omitted.
  # Relocated-doctrine skill pins (ADR-0007, decision D-2): Orchestration
  # Patterns, Session Reuse, and Failed Review Classification move out of
  # the always-loaded shared body into on-demand skills under the new
  # mandatory skills/orchestration/ directory, each named by a one-line
  # load trigger in the body at its moment of use. The doctrine's invariant
  # markers relocate with it — the marker count may change, but no
  # invariant's validator coverage drops (AC-56, AC-60). Enforced:
  #   (a) each relocated skill file exists;
  #   (b) each carries its relocated hard-rule marker (case-insensitive,
  #       fixed-string, against the skill file that now holds it);
  #   (c) the always-loaded body names each skill (the load trigger —
  #       reachable on demand, AC-56);
  #   (d) the relocated doctrine is gone from the always-loaded Odin
  #       surface — a surviving copy would be a hand-synced restatement
  #       (AC-57) and would pay nothing back (AC-53/AC-54); the body keeps
  #       only the load trigger.
  local orchestration_dir="$SKILLS_DIR/orchestration"
  local relocation_slugs='odin-orchestration-patterns odin-session-reuse odin-failed-review-classification'
  local reloc_slug reloc_skill_file
  for reloc_slug in $relocation_slugs; do
    reloc_skill_file="$orchestration_dir/$reloc_slug/SKILL.md"
    if [ ! -f "$reloc_skill_file" ]; then
      fail_msg "$(rel "$reloc_skill_file"): relocated-doctrine skill not found — '$reloc_slug' must exist under skills/orchestration/ and carry the doctrine relocated from scripts/odin-generator/shared-body.template.md (fix: restore the file from git, or author it per ADR-0007; then re-run: bash scripts/validate.sh)"
      FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    fi
  done

  local relocated_pins=(
    "odin-orchestration-patterns|never discover them at dispatch"
    "odin-session-reuse|never guess at a session identity"
    "odin-failed-review-classification|no bypassing specialist review"
    "odin-failed-review-classification|Baseline error"
  )
  local reloc_pin reloc_marker
  for reloc_pin in "${relocated_pins[@]}"; do
    reloc_slug="${reloc_pin%%|*}"
    reloc_marker="${reloc_pin#*|}"
    reloc_skill_file="$orchestration_dir/$reloc_slug/SKILL.md"
    [ -f "$reloc_skill_file" ] || continue
    if ! grep -iF "$reloc_marker" "$reloc_skill_file" >/dev/null 2>&1; then
      fail_msg "$(rel "$reloc_skill_file"): missing relocated invariant marker: '$reloc_marker' (fix: restore the marked doctrine in this skill file — it relocated here from scripts/odin-generator/shared-body.template.md per ADR-0007, decision D-2; then re-run: bash scripts/validate.sh)"
      FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    fi
  done

  for reloc_slug in $relocation_slugs; do
    if ! grep -iF "$reloc_slug" "$odin_file" >/dev/null 2>&1; then
      fail_msg "odin-autonomous.md: missing load trigger for relocated doctrine skill '$reloc_slug' — the always-loaded body must name the skill in a one-line trigger at its moment of use (fix: add the trigger line in scripts/odin-generator/shared-body.template.md; then run: scripts/generate-odin-agents.sh)"
      FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    fi
  done

  local absence_markers=(
    "never discover them at dispatch"
    "never guess at a session identity"
    "no bypassing specialist review"
    "Baseline error"
  )
  local absence_file
  for absence_file in \
    "$SCRIPT_DIR/odin-generator/shared-body.template.md" \
    "$AGENTS_DIR"/odin-*.md
  do
    [ -f "$absence_file" ] || continue
    for reloc_marker in "${absence_markers[@]}"; do
      if grep -iF "$reloc_marker" "$absence_file" >/dev/null 2>&1; then
        fail_msg "$(rel "$absence_file"): relocated-doctrine marker still present in the always-loaded body: '$reloc_marker' (fix: the doctrine relocated to skills/orchestration/ per ADR-0007 — keep only the one-line load trigger here; edit scripts/odin-generator/shared-body.template.md, then run: scripts/generate-odin-agents.sh)"
        FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
      fi
    done
  done

  # Verdict-block grammar pins (ADR-0004): every Heimdall review report opens
  # with exactly one fenced `yggdrasil-verdict` block — one `Verdict:` line
  # (the conjunction for a multi-output review) and one `Output:` line per
  # reviewed output. The grammar is defined once, here in the Heimdall
  # workflow template; Odin's doctrine names the fence tag and states the
  # handling rules without restating the grammar (the markers above pin that
  # reference). These pins hold the template to the grammar's fixed lines so
  # the block cannot silently lose its shape.
  local verdict_template="$SCRIPT_DIR/subagent-generator/heimdall.workflow.template.md"
  if [ ! -f "$verdict_template" ]; then
    fail_msg "$(rel "$verdict_template"): Heimdall workflow template not found (fix: broken checkout — restore the file from git; no template edit applies)"
    FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
  else
    local verdict_pins=(
      '```yggdrasil-verdict'
      'Verdict: PASS | PASS-WITH-NOTES | BLOCKED'
      'Output: <output name or path> — PASS | PASS-WITH-NOTES | BLOCKED'
    )
    local pin
    for pin in "${verdict_pins[@]}"; do
      if ! grep -iF "$pin" "$verdict_template" >/dev/null 2>&1; then
        fail_msg "$(rel "$verdict_template"): missing verdict-block grammar line: '$pin' (fix: restore the fenced yggdrasil-verdict block grammar in scripts/subagent-generator/heimdall.workflow.template.md — its single definition site; then run: scripts/generate-subagents.sh)"
        FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
      fi
    done
  fi

  # Forbidden internal-verdict grammar (ADR-0005): the quotable one-line
  # internal-verdict grammars were removed from the doctrine because they
  # leaked into user-visible output as copyable templates (ADR-0025 —
  # a decision record since removed with docs/architecture/; rationale
  # restated here). The literals live
  # only in scripts/forbidden-grammar.list, their single source, and are
  # read here at run time: a source edit reflects on the next validation
  # run with no second hand-edit, and a missing, unreadable, or empty
  # source file is itself a validation failure — the leak police can never
  # silently run without its list.
  local forbidden_file="$SCRIPT_DIR/forbidden-grammar.list"
  local forbidden_markers=()
  local list_failed=0
  if [ ! -f "$forbidden_file" ]; then
    fail_msg "$(rel "$forbidden_file"): forbidden-grammar source file not found (fix: broken checkout — restore the file from git; it is the single source this check reads at run time; no template edit applies)"
    FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    list_failed=1
  elif [ ! -r "$forbidden_file" ]; then
    fail_msg "$(rel "$forbidden_file"): forbidden-grammar source file is not readable (fix: restore read permission on the named file; then re-run: bash scripts/validate.sh)"
    FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
    list_failed=1
  else
    local fline
    while IFS= read -r fline || [ -n "$fline" ]; do
      case "$fline" in
        ''|'#'*) continue ;;
        *) forbidden_markers+=("$fline") ;;
      esac
    done < "$forbidden_file"
    if [ "${#forbidden_markers[@]}" -eq 0 ]; then
      fail_msg "$(rel "$forbidden_file"): forbidden-grammar source file holds no literals (empty or comments only) (fix: restore the literals from git; then re-run: bash scripts/validate.sh)"
      FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
      list_failed=1
    fi
  fi

  if [ "$list_failed" -eq 0 ]; then
    # Each literal must be absent (case-insensitive fixed-string match) from
    # the Odin generator sources, the generated agents, and every skill file.
    # Any hit means a quotable verdict grammar crept back into the doctrine.
    local scan_file hint
    for scan_file in \
      "$SCRIPT_DIR/odin-generator/shared-body.template.md" \
      "$SCRIPT_DIR/odin-generator/preamble.template.md" \
      "$SCRIPT_DIR"/odin-generator/communication-policy-*.fragment.md \
      "$AGENTS_DIR"/odin-*.md \
      "$SKILLS_DIR"/*/*/SKILL.md
    do
      [ -f "$scan_file" ] || continue
      case "$scan_file" in
        "$AGENTS_DIR"/odin-*.md) hint=$(hint_agent body "$(basename "$scan_file")") ;;
        "$SCRIPT_DIR"/odin-generator/*) hint='(fix: remove the verdict grammar from this template; then run: scripts/generate-odin-agents.sh)' ;;
        *) hint="$HINT_RERUN" ;;
      esac
      for marker in "${forbidden_markers[@]}"; do
        if grep -iF "$marker" "$scan_file" >/dev/null 2>&1; then
          fail_msg "$(rel "$scan_file"): forbidden verdict-grammar marker present: '$marker' $hint"
          FAIL_PARITY_MARKERS=$((FAIL_PARITY_MARKERS + 1))
        fi
      done
    done
  fi

  if [ "$FAIL_PARITY_MARKERS" -eq 0 ]; then
    pass_msg "all ${#markers[@]} invariant markers present in odin-autonomous.md; relocated-doctrine markers enforced against skills/orchestration/ with load triggers in the body and no restatement left in it; verdict-block grammar pinned in the Heimdall workflow template; ${#forbidden_markers[@]} forbidden-grammar literals (read from scripts/forbidden-grammar.list) absent from template, agents, and skills"
  else
    info_msg "${C_RED}${FAIL_PARITY_MARKERS} invariant marker failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 8 — Command file validation.
#
# Verifies that command files in commands/*.md have:
# (a) Required frontmatter present (`description` at minimum).
# (b) An `agent` field pinned to exactly `yggdrasil/odin-interactive` — the
#     v2 path-derived ID of the installed agents/yggdrasil/odin-interactive.md
#     (commands always target the interactive orchestrator; this tripwire
#     also prevents specialist-targeted commands and stale v1 display names).
# (c) `subagent: false` required (force the current session); the deprecated
#     `subtask` key is forbidden (clean cutover — v2 accepts it as an alias,
#     but a mixed file hides the real field in force).
# (d) Template body is non-empty (references $ARGUMENTS or contains instructions).
# ---------------------------------------------------------------------------
FAIL_COMMANDS=0
COMMANDS_DIR="$REPO_ROOT/commands"

check_commands() {
  heading "Check 8: Command file validation (commands/*.md)"

  # If commands directory doesn't exist, that's OK (not an error).
  if [ ! -d "$COMMANDS_DIR" ]; then
    pass_msg "commands directory does not exist (optional)"
    return
  fi

  local file agent subagent
  while IFS= read -r -d '' file; do
    # Check frontmatter parses and has required fields.
    if ! extract_frontmatter "$file" >/dev/null 2>&1; then
      fail_msg "$(rel "$file"): malformed frontmatter (missing opening/closing '---') $HINT_RERUN"
      FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
      continue
    fi
    if ! frontmatter_has_key "$file" "description"; then
      fail_msg "$(rel "$file"): frontmatter missing required key 'description' $HINT_RERUN"
      FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
    fi

    # Check agent field: required, pinned to the interactive orchestrator's
    # namespaced v2 agent ID (install layout: agents/yggdrasil/odin-interactive.md).
    if frontmatter_has_key "$file" "agent"; then
      agent=$(frontmatter_value "$file" "agent")
      if [ "$agent" != "yggdrasil/odin-interactive" ]; then
        fail_msg "$(rel "$file"): agent field '$agent' must be exactly 'yggdrasil/odin-interactive' (the v2 path-derived agent ID) $HINT_RERUN"
        FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
      fi
    else
      fail_msg "$(rel "$file"): frontmatter missing required key 'agent' (must be 'yggdrasil/odin-interactive') $HINT_RERUN"
      FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
    fi

    # Check subagent field: required, must be exactly `false` (current session).
    if frontmatter_has_key "$file" "subagent"; then
      subagent=$(frontmatter_value "$file" "subagent")
      if [ "$subagent" != "false" ]; then
        fail_msg "$(rel "$file"): subagent field must be 'false' (got '$subagent') $HINT_RERUN"
        FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
      fi
    else
      fail_msg "$(rel "$file"): frontmatter missing required key 'subagent' (must be 'false') $HINT_RERUN"
      FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
    fi

    # Forbid the deprecated v1 `subtask` key (clean cutover).
    if frontmatter_has_key "$file" "subtask"; then
      fail_msg "$(rel "$file"): frontmatter contains deprecated v1 key 'subtask' (use 'subagent') $HINT_RERUN"
      FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
    fi

    # Check template body is non-empty (everything after frontmatter).
    # Extract the body: skip frontmatter, then check if anything remains.
    local body
    body=$(awk '
      NR == 1 { if ($0 != "---") exit 2; opened = 1; next }
      opened && $0 == "---" { closed = 1; next }
      closed { print }
    ' "$file" 2>/dev/null || true)
    
    # Trim leading/trailing whitespace from body.
    body=$(printf '%s\n' "$body" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
    
    if [ -z "$body" ]; then
      fail_msg "$(rel "$file"): template body is empty (must contain instructions) $HINT_RERUN"
      FAIL_COMMANDS=$((FAIL_COMMANDS + 1))
    fi
  done < <(find "$COMMANDS_DIR" -name "*.md" -print0 2>/dev/null | sort -z)

  if [ "$FAIL_COMMANDS" -eq 0 ]; then
    pass_msg "all command files have valid frontmatter and templates"
  else
    info_msg "${C_RED}${FAIL_COMMANDS} command file failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 9 — Mandatory-skill isolation from optional skills.
#
# Skills in the mandatory feature directories are installed unconditionally, so
# they must be complete on a mandatory-only install. Referencing a skill that
# ships only with an optional agent bundle is therefore a hidden dependency:
# the reference silently dangles for a user who declined the optional skills.
# For every .md file under a mandatory feature directory, this check fails if
# the file names the slug of any skill directory under an OPTIONAL root.
#
# Neither slug list is hardcoded — both are derived from the tree at check time
# so new, renamed, or removed skills are picked up automatically:
#   * mandatory feature directories come from MANDATORY_SKILL_DIRS (mirroring
#     setup.sh);
#   * optional roots are every skills/*/ directory that is neither a mandatory
#     feature directory nor the shared/ scaffold, and the optional slugs are
#     the skill directories inside them.
#
# Allowed by construction: a mandatory skill's own slug and any mandatory ->
# mandatory cross-reference, because only optional slugs are ever searched for.
# A slug that exists under BOTH an optional root and a mandatory feature
# directory is dropped from the search list for the same reason.
#
# Matching uses hyphen-aware word boundaries so a shorter optional slug cannot
# match inside a longer mandatory one (e.g. optional `a-b` inside `a-b-c`).
# ---------------------------------------------------------------------------
FAIL_MANDATORY_ISOLATION=0

# The mandatory feature directories — mirrors MANDATORY_SKILL_DIRS in setup.sh.
# Keep the two in sync. Every other skills/*/ root is optional: an agent bundle
# (skills/<agent>/) the user may decline, or the shared/ scaffold.
MANDATORY_SKILL_DIRS='research memories deliberation engineering architecture tdd orchestration'

# Is $1 the name of a mandatory feature directory?
is_mandatory_skill_dir() {
  case " $MANDATORY_SKILL_DIRS " in
    *" $1 "*) return 0 ;;
  esac
  return 1
}

# Print the slug of every skill directory under a mandatory feature directory.
mandatory_skill_slugs() {
  local feature dir
  for feature in $MANDATORY_SKILL_DIRS; do
    [ -d "$SKILLS_DIR/$feature" ] || continue
    for dir in "$SKILLS_DIR/$feature"/*/; do
      [ -d "$dir" ] || continue
      basename "$dir"
    done
  done
}

# Print the slug of every skill directory under an optional root — any
# skills/*/ that is neither a mandatory feature directory nor shared/.
optional_skill_slugs() {
  local root rootname dir
  for root in "$SKILLS_DIR"/*/; do
    [ -d "$root" ] || continue
    rootname=$(basename "$root")
    [ "$rootname" = "shared" ] && continue
    is_mandatory_skill_dir "$rootname" && continue
    for dir in "$root"*/; do
      [ -d "$dir" ] || continue
      basename "$dir"
    done
  done
}

# NUL-delimited, sorted list of every .md file under a mandatory feature
# directory (SKILL.md plus companion files such as templates).
mandatory_skill_md_files() {
  local feature
  for feature in $MANDATORY_SKILL_DIRS; do
    [ -d "$SKILLS_DIR/$feature" ] || continue
    find "$SKILLS_DIR/$feature" -name '*.md' -print0
  done | sort -z
}

check_mandatory_isolation() {
  heading "Check 9: Mandatory-skill isolation from optional skills"

  local mandatory_slugs optional_slugs search_slugs slug
  mandatory_slugs=$(mandatory_skill_slugs)
  optional_slugs=$(optional_skill_slugs)

  # Build the search list: optional slugs minus any that also exist as a
  # mandatory skill (a name collision there means the reference is
  # mandatory -> mandatory, which is allowed).
  search_slugs=""
  while IFS= read -r slug; do
    [ -n "$slug" ] || continue
    if printf '%s\n' "$mandatory_slugs" | grep -Fxq "$slug"; then
      continue
    fi
    search_slugs="${search_slugs}${slug}
"
  done <<EOF
$optional_slugs
EOF

  if [ -z "$search_slugs" ]; then
    pass_msg "no optional skill directories present; nothing to isolate against"
    return
  fi

  local file pattern hit
  while IFS= read -r -d '' file; do
    while IFS= read -r slug; do
      [ -n "$slug" ] || continue
      pattern='(^|[^A-Za-z0-9_-])'"$slug"'([^A-Za-z0-9_-]|$)'
      while IFS= read -r hit; do
        [ -n "$hit" ] || continue
        fail_msg "$(rel "$file"): line ${hit%%:*}: references optional skill '$slug' $HINT_RERUN"
        FAIL_MANDATORY_ISOLATION=$((FAIL_MANDATORY_ISOLATION + 1))
      done <<EOF
$(grep -nE "$pattern" "$file" 2>/dev/null || true)
EOF
    done <<EOF
$search_slugs
EOF
  done < <(mandatory_skill_md_files)

  if [ "$FAIL_MANDATORY_ISOLATION" -eq 0 ]; then
    pass_msg "no mandatory-directory skill references an optional skill"
  else
    info_msg "${C_RED}${FAIL_MANDATORY_ISOLATION} mandatory-isolation violation(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 10 — No license texts under skills/.
#
# setup.sh copies the whole skills/ tree into the user's config home with no
# filename filtering, so any LICENSE file placed there is installed onto every
# user's machine — licensing/legal texts must never ship that way. This check
# is a repo-wide sweep: it fails on any entry matching LICENSE* (case-
# insensitive: LICENSE, LICENSE.txt, license.md, ...) anywhere under skills/,
# regardless of whether the containing directory is mandatory or optional.
# Third-party license texts belong in the repo-root LICENSES/ directory, which
# setup.sh never copies.
# ---------------------------------------------------------------------------
FAIL_SKILLS_LICENSE=0

check_skills_license() {
  heading "Check 10: No license texts under skills/"

  local file
  while IFS= read -r -d '' file; do
    fail_msg "$(rel "$file"): license texts under skills/ are installed wholesale by setup.sh; move it to LICENSES/ (fix: move the file to LICENSES/ at the repo root — setup.sh never copies that directory; then re-run: bash scripts/validate.sh)"
    FAIL_SKILLS_LICENSE=$((FAIL_SKILLS_LICENSE + 1))
  done < <(find "$SKILLS_DIR" -iname 'LICENSE*' -print0 | sort -z)

  if [ "$FAIL_SKILLS_LICENSE" -eq 0 ]; then
    pass_msg "no LICENSE* entry anywhere under skills/"
  else
    info_msg "${C_RED}${FAIL_SKILLS_LICENSE} license-placement violation(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 11 — Odin permission property (no file tools).
#
# Odin's permission array is deny-all-first with no file-action exceptions:
# the orchestrator holds no file tools by design — its role boundaries
# (never reading Workfiles, never reading artifacts, acting only on
# executive summaries) are enforced by capability, not instruction. No
# read/edit/glob/grep/write rule — on any resource, with effect allow or
# ask — may appear in the preamble template or in any generated Odin
# file; the four deleted filename-scoped read/edit grants are the
# regression this guards against, and an ask rule opens a user-mediated
# pathway deny-all would otherwise refuse, so it widens the boundary too.
# The check fails when:
#   (a) the deny-all first rule is missing or not first in the preamble
#       template,
#   (b) any file-action rule with effect allow or ask appears in the
#       preamble template or in any generated agents/odin-*.md file.
# The property is asserted structurally against the preamble template — the
# single source of all three generated Odin files — and against the
# generated files themselves (held byte-identical to the template by
# Check 4, so a divergence on either side is caught); no second hand-synced
# copy of the array exists.
# ---------------------------------------------------------------------------
FAIL_ODIN_PERMISSIONS=0

check_odin_permissions() {
  heading "Check 11: Odin permission property (no file tools)"

  local preamble="$SCRIPT_DIR/odin-generator/preamble.template.md"
  local hint
  hint=$(hint_agent frontmatter odin-autonomous.md)

  if [ ! -f "$preamble" ]; then
    fail_msg "scripts/odin-generator/preamble.template.md: not found (fix: restore the template from git — a missing template is a broken checkout; then run: scripts/generate-odin-agents.sh)"
    FAIL_ODIN_PERMISSIONS=$((FAIL_ODIN_PERMISSIONS + 1))
    return
  fi

  # The permissions block's rule lines, in array order.
  local rules
  rules=$(extract_frontmatter "$preamble" 2>/dev/null | awk '
    /^permissions:/ { inperm = 1; next }
    inperm && /^[^[:space:]]/ { inperm = 0 }
    inperm && /^[[:space:]]*-/ { print }
  ' || true)

  if [ -z "$rules" ]; then
    fail_msg "scripts/odin-generator/preamble.template.md: permissions block not found or has no rule lines $hint"
    FAIL_ODIN_PERMISSIONS=$((FAIL_ODIN_PERMISSIONS + 1))
    return
  fi

  # (a) The first rule must be the deny-all rule.
  local first first_action first_resource first_effect
  first=$(printf '%s\n' "$rules" | sed -n '1p')
  first_action=$(perm_field "$first" action)
  first_resource=$(perm_field "$first" resource)
  first_effect=$(perm_field "$first" effect)
  if [ "$first_action" != "*" ] || [ "$first_resource" != "*" ] || [ "$(lower_case "$first_effect")" != "deny" ]; then
    fail_msg "scripts/odin-generator/preamble.template.md: first permissions rule must be the deny-all rule (got: $first) $hint"
    FAIL_ODIN_PERMISSIONS=$((FAIL_ODIN_PERMISSIONS + 1))
  fi

  # (b): walk every rule of the preamble template and of each generated
  # Odin file. No file-action rule may carry a non-deny effect — any
  # allow or ask re-opens a file-access pathway (the four deleted
  # workspace-glob read/edit grants are the regression this guards
  # against); a deny can only narrow and is always accepted.
  local scan_file file_rules line action resource effect
  for scan_file in "$preamble" "$AGENTS_DIR"/odin-*.md; do
    [ -f "$scan_file" ] || continue
    file_rules=$(extract_frontmatter "$scan_file" 2>/dev/null | awk '
      /^permissions:/ { inperm = 1; next }
      inperm && /^[^[:space:]]/ { inperm = 0 }
      inperm && /^[[:space:]]*-/ { print }
    ' || true)
    while IFS= read -r line || [ -n "$line" ]; do
      [ -n "$line" ] || continue
      action=$(perm_field "$line" action)
      resource=$(perm_field "$line" resource)
      effect=$(perm_field "$line" effect)
      if [ -z "$action" ] || [ -z "$resource" ] || [ -z "$effect" ]; then
        fail_msg "$(rel "$scan_file"): unparseable permissions rule (expected the single-line rule form, values quoted or bare): $line $hint"
        FAIL_ODIN_PERMISSIONS=$((FAIL_ODIN_PERMISSIONS + 1))
        continue
      fi
      case "$(lower_case "$action")" in
        read|edit|glob|grep|write)
          # Odin holds no file tools by design: any non-deny effect on a
          # file action is a forbidden widening — `allow` grants access
          # outright, `ask` gates it behind user confirmation, and both
          # fail alike.
          if [ "$(lower_case "$effect")" != "deny" ]; then
            fail_msg "$(rel "$scan_file"): file-action rule with a non-deny effect — Odin holds no file tools, so any file-action allow or ask fails: $line $hint"
            FAIL_ODIN_PERMISSIONS=$((FAIL_ODIN_PERMISSIONS + 1))
          fi
          ;;
      esac
    done <<< "$file_rules"
  done

  if [ "$FAIL_ODIN_PERMISSIONS" -eq 0 ]; then
    pass_msg "deny-all first; no non-deny file-action rules in the preamble template or any generated Odin file"
  else
    info_msg "${C_RED}${FAIL_ODIN_PERMISSIONS} permission-property failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# CHECK 12 — Memory entry-schema divergence guard.
#
# The memory entry schema exists twice inside the memory-curation skill: the
# operative frontmatter schema and the copy embedded in the README canonical
# template that every project's .yggdrasil-memory/README.md is generated from.
# Both homes are structurally required — the second is scaffolded into target
# projects — so the sync between them is validation-guarded rather than
# hand-maintained. The skill must contain exactly two ```yaml fenced blocks
# (these two copies and nothing else): a missing block, an extra one, an
# unterminated fence, or any difference between the two copies fails. A schema
# change still edits two copies; the guard turns a forgotten second edit into
# a validation failure instead of silent drift.
# ---------------------------------------------------------------------------
FAIL_MEMORY_SCHEMA=0

check_memory_schema() {
  heading "Check 12: Memory entry-schema divergence guard"

  local skill="$SKILLS_DIR/memories/brokk-memory-curation/SKILL.md"

  if [ ! -f "$skill" ]; then
    fail_msg "$(rel "$skill"): not found (fix: broken checkout — restore the file from git; no template edit applies)"
    FAIL_MEMORY_SCHEMA=$((FAIL_MEMORY_SCHEMA + 1))
    return
  fi

  # One pass over the skill: count the ```yaml fenced blocks, require every
  # fence to close, and compare the two blocks byte-for-byte. Exit status:
  # 0 = exactly two terminated, identical blocks; 1 = wrong block count
  # (the count is printed for the failure message); 2 = an unterminated
  # fence; 3 = the two blocks differ. Fence-shape-based, not
  # line-number-pinned, so prose edits cannot silently shift what is
  # compared — and a deleted block shrinks the count instead of letting one
  # copy be compared against itself.
  local out='' rc=0
  out=$(awk '
    /^```yaml[[:space:]]*$/ { n++; open = 1; next }
    open && /^```/ { open = 0; closed[n] = 1; next }
    open { block[n] = block[n] $0 "\n" }
    END {
      if (n != 2) { print n; exit 1 }
      if (!closed[1] || !closed[2]) { exit 2 }
      if (block[1] != block[2]) { exit 3 }
    }
  ' "$skill") || rc=$?

  case "$rc" in
    0)
      pass_msg "memory entry-schema copies identical (operative schema and canonical-template copy)"
      ;;
    1)
      fail_msg "$(rel "$skill"): expected exactly 2 fenced yaml schema blocks (the operative frontmatter schema + the copy embedded in the README canonical template); found $out $HINT_RERUN"
      FAIL_MEMORY_SCHEMA=$((FAIL_MEMORY_SCHEMA + 1))
      ;;
    2)
      fail_msg "$(rel "$skill"): an entry-schema yaml block has an unterminated fence (no closing fence line) $HINT_RERUN"
      FAIL_MEMORY_SCHEMA=$((FAIL_MEMORY_SCHEMA + 1))
      ;;
    3)
      fail_msg "$(rel "$skill"): the two entry-schema copies diverge (operative frontmatter schema vs the copy embedded in the README canonical template) — edit both copies in the same change and keep them identical $HINT_RERUN"
      FAIL_MEMORY_SCHEMA=$((FAIL_MEMORY_SCHEMA + 1))
      ;;
  esac

  if [ "$FAIL_MEMORY_SCHEMA" -ne 0 ]; then
    info_msg "${C_RED}${FAIL_MEMORY_SCHEMA} schema-guard failure(s)${C_RESET}"
  fi
}

# ---------------------------------------------------------------------------
# Main.
# ---------------------------------------------------------------------------
main() {
  printf '%s\n' "${C_BOLD}Yggdrasil validation — read-only structural checks${C_RESET}"
  printf '%s\n' "repository root: $(rel "$REPO_ROOT") ($REPO_ROOT)"
  printf '\n'

  # Guard: required directories must exist.
  if [ ! -d "$AGENTS_DIR" ]; then
    fail_msg "agents directory not found: $AGENTS_DIR (fix: broken checkout — restore the directory from git; no template edit applies)"
    exit 2
  fi
  if [ ! -d "$SKILLS_DIR" ]; then
    fail_msg "skills directory not found: $SKILLS_DIR (fix: broken checkout — restore the directory from git; no template edit applies)"
    exit 2
  fi

  check_frontmatter
  printf '\n'
  check_sections
  printf '\n'
  check_slug_match
  printf '\n'
  check_agent_freshness
  printf '\n'
  check_isolation
  printf '\n'
  check_capabilities
  printf '\n'
  check_parity_markers
  printf '\n'
  check_commands
  printf '\n'
  check_mandatory_isolation
  printf '\n'
  check_skills_license
  printf '\n'
  check_odin_permissions
  printf '\n'
  check_memory_schema
  printf '\n'

  # ---- Final summary -------------------------------------------------------
  local total=$((FAIL_FRONTMATTER + FAIL_SECTIONS + FAIL_SLUG + FAIL_ODIN_FRESHNESS + FAIL_ISOLATION + FAIL_CAPABILITIES + FAIL_PARITY_MARKERS + FAIL_COMMANDS + FAIL_MANDATORY_ISOLATION + FAIL_SKILLS_LICENSE + FAIL_ODIN_PERMISSIONS + FAIL_MEMORY_SCHEMA))

  heading "Summary"
  printf '  %-34s %s\n' "Frontmatter parse:"        "$(fmt_count "$FAIL_FRONTMATTER")"
  printf '  %-34s %s\n' "Required sections/order:"  "$(fmt_count "$FAIL_SECTIONS")"
  printf '  %-34s %s\n' "Slug/name match:"          "$(fmt_count "$FAIL_SLUG")"
  printf '  %-34s %s\n' "Agent freshness:"          "$(fmt_count "$FAIL_ODIN_FRESHNESS")"
  printf '  %-34s %s\n' "Subagent isolation:"       "$(fmt_count "$FAIL_ISOLATION")"
  printf '  %-34s %s\n' "Capability mirror:"        "$(fmt_count "$FAIL_CAPABILITIES")"
  printf '  %-34s %s\n' "Parity markers:"           "$(fmt_count "$FAIL_PARITY_MARKERS")"
  printf '  %-34s %s\n' "Command files:"            "$(fmt_count "$FAIL_COMMANDS")"
  printf '  %-34s %s\n' "Mandatory-skill isolation:" "$(fmt_count "$FAIL_MANDATORY_ISOLATION")"
  printf '  %-34s %s\n' "License texts under skills/:" "$(fmt_count "$FAIL_SKILLS_LICENSE")"
  printf '  %-34s %s\n' "Odin permission property:" "$(fmt_count "$FAIL_ODIN_PERMISSIONS")"
  printf '  %-34s %s\n' "Memory-schema divergence guard:" "$(fmt_count "$FAIL_MEMORY_SCHEMA")"
  printf '  %s\n' "----------------------------------------------------"
  printf '  %-34s %s\n' "Total failures:" "$total"
  printf '\n'

  if [ "$total" -eq 0 ]; then
    printf '%s\n' "${C_BOLD}${C_GREEN}RESULT: PASS${C_RESET}"
    exit 0
  else
    printf '%s\n' "${C_BOLD}${C_RED}RESULT: FAIL (${total} failure(s))${C_RESET}"
    exit 1
  fi
}

# Format a per-check count with color: green "OK" for zero, red count otherwise.
fmt_count() {
  if [ "$1" -eq 0 ]; then
    printf '%s' "${C_GREEN}0 (OK)${C_RESET}"
  else
    printf '%s' "${C_RED}$1 failure(s)${C_RESET}"
  fi
}

main "$@"
