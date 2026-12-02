#!/usr/bin/env bash
#
# setup.sh — Install Yggdrasil agent, skill, and command definitions into the
# OpenCode config directories (default base: ~/.config/opencode; override via
# OPENCODE_CONFIG_BASE or -c/--config-base).
#
# Clean replacement. Same-named files are overwritten in place with no backup
# copies (the config directory's own version control is the recovery surface),
# and stale files left behind by older Yggdrasil versions are removed. A file
# counts as stale only when the checkout's git history shows its path was ever
# shipped AND its content still matches a shipped version byte-for-byte;
# user-added and locally-modified files are preserved. Without usable history
# (tarball, curl-pipe, shallow clone) the cleanup degrades conservatively:
# agents/ and commands/ only, skills/ stays add-only.

set -o errexit
set -o nounset
set -o pipefail

# ── Output helpers ──────────────────────────────────────────────────────────

BOLD="\033[1m"
GREEN="\033[0;32m"
YELLOW="\033[0;33m"
RED="\033[0;31m"
NC="\033[0m"

info()  { printf "${BOLD}📁  %s${NC}\n" "$*"; }
ok()    { printf "${GREEN}✅  %s${NC}\n" "$*"; }
warn()  { printf "${YELLOW}⚠️   %s${NC}\n" "$*"; }
err()   { printf "${RED}❌  %s${NC}\n" "$*" >&2; }

# ── Command-line arguments ──────────────────────────────────────────────────

ASSUME_YES=false   # -y/--yes/--force: skip prompts (CI / curl-pipe installs)
CONFIG_BASE=""     # precedence: CLI flag > OPENCODE_CONFIG_BASE > default
DRY_RUN=false      # --dry-run: list removal candidates, change nothing

usage() {
    cat <<'EOF'
Usage: setup.sh [OPTIONS]

Install Yggdrasil agent and skill definitions into your OpenCode
configuration (by default, ~/.config/opencode/{agents,skills}/yggdrasil/).

Options:
  -c PATH, --config-base PATH   Set the OpenCode config base directory.
                                Defaults to ~/.config/opencode.
                                May also be set via OPENCODE_CONFIG_BASE env var.
  -y, --yes, --force            Skip the confirmation prompt and proceed. Required for
                                non-interactive installs (CI, or `curl ... | bash`).
  --dry-run                     List the stale files and legacy backups an install
                                would remove; change nothing and exit.
  -h, --help                    Show this help and exit.

By default, if the target directories already contain files, you will be
prompted (y/N, default No) before continuing. The install is a clean
replacement: same-named Yggdrasil files are overwritten in place with no
backup copies (your config directory's own version control is the recovery
surface), stale files from older Yggdrasil versions are removed, and files
you added or modified yourself are preserved.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -c|--config-base)
            OPT="$1"
            shift
            if [ "$#" -eq 0 ] || [ -z "$1" ] || [ "${1:0:1}" = "-" ]; then
                err "Option ${OPT} requires a non-empty path argument."
                usage >&2
                exit 2
            fi
            CONFIG_BASE="$1"
            ;;
        --config-base=*)
            CONFIG_BASE="${1#--config-base=}"
            if [ -z "$CONFIG_BASE" ]; then
                err "Option --config-base= requires a non-empty path argument."
                usage >&2
                exit 2
            fi
            ;;
        -y|--yes|--force)
            ASSUME_YES=true
            ;;
        --dry-run)
            DRY_RUN=true
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --)
            shift
            break
            ;;
        -*)
            err "Unknown option: $1"
            usage >&2
            exit 2
            ;;
        *)
            err "Unexpected argument: $1"
            usage >&2
            exit 2
            ;;
    esac
    shift
done

# No positional operands, including after `--`.
if [ "$#" -gt 0 ]; then
    err "Unexpected argument: $1"
    usage >&2
    exit 2
fi

# ── Resolve script location (symlink-safe, macOS/Linux portable) ────────────

SCRIPT_SOURCE="${BASH_SOURCE[0]:-$0}"
while [ -h "$SCRIPT_SOURCE" ]; do
  SCRIPT_DIR="$(cd -P "$(dirname "$SCRIPT_SOURCE")" && pwd)"
  SCRIPT_SOURCE="$(readlink "$SCRIPT_SOURCE")"
  [[ $SCRIPT_SOURCE != /* ]] && SCRIPT_SOURCE="${SCRIPT_DIR}/${SCRIPT_SOURCE}"
done
SCRIPT_DIR="$(cd -P "$(dirname "$SCRIPT_SOURCE")" && pwd)"

# ── Compute config base path ────────────────────────────────────────────────

# An EMPTY (not just unset) HOME would make DST_BASE resolve to "/.config/…".
if [ -z "${HOME:-}" ]; then
    err "Refusing to install: HOME is empty."
    err "Set HOME to your home directory and re-run."
    exit 1
fi

if [ -z "$CONFIG_BASE" ]; then
    CONFIG_BASE="${OPENCODE_CONFIG_BASE:-}"
fi
if [ -z "$CONFIG_BASE" ]; then
    CONFIG_BASE="${HOME}/.config/opencode"
fi

# Normalize: trim whitespace, expand leading ~, strip trailing slashes.
CONFIG_BASE="$(printf '%s\n' "$CONFIG_BASE" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
case "$CONFIG_BASE" in
    ~)  CONFIG_BASE="$HOME" ;;
    ~*) CONFIG_BASE="${HOME}${CONFIG_BASE#\~}" ;;
esac
while [ "${CONFIG_BASE%/}" != "$CONFIG_BASE" ]; do
    CONFIG_BASE="${CONFIG_BASE%/}"
done
if [ -z "$CONFIG_BASE" ]; then
    err "Refusing to install: config base path is empty after normalization."
    err "Check your OPENCODE_CONFIG_BASE setting or --config-base flag."
    exit 2
fi

# ── Configuration ───────────────────────────────────────────────────────────

SRC_AGENTS="${SCRIPT_DIR}/agents"
SRC_SKILLS="${SCRIPT_DIR}/skills"
SRC_COMMANDS="${SCRIPT_DIR}/commands/yggdrasil"
SRC_GENERATOR="${SCRIPT_DIR}/config-home/generate-capabilities.sh"

DST_BASE="$CONFIG_BASE"
DST_AGENTS="${DST_BASE}/agents/yggdrasil"
DST_SKILLS="${DST_BASE}/skills/yggdrasil"
DST_COMMANDS="${DST_BASE}/commands/yggdrasil"
DST_CONFIG_HOME="${DST_BASE}/yggdrasil"
DST_CUSTOM_CAPS="${DST_CONFIG_HOME}/custom-capabilities.yaml"
DST_GENERATOR="${DST_CONFIG_HOME}/generate-capabilities.sh"

# Mandatory skill folders: everything inside installs unconditionally — the
# always-installed commands and Odin's workflow/memory mechanisms depend on
# these skills with no fallback (see README). Every other skills/ subdirectory
# holds optional skills, gated by the prompt below.
MANDATORY_SKILL_DIRS="research memories deliberation engineering architecture tdd orchestration"

# ── Pre-flight checks ───────────────────────────────────────────────────────

for dir in "$SRC_AGENTS" "$SRC_SKILLS" "$SRC_COMMANDS"; do
    if [ ! -d "$dir" ]; then
        err "Source directory not found: ${dir}"
        err "Run this script from the Yggdrasil repository root."
        exit 1
    fi
done
for feature in $MANDATORY_SKILL_DIRS; do
    if [ ! -d "${SRC_SKILLS}/${feature}" ]; then
        err "Mandatory skill folder not found: ${SRC_SKILLS}/${feature}"
        err "The checkout looks incomplete or corrupted."
        exit 1
    fi
done
for f in "$SRC_GENERATOR" "${SCRIPT_DIR}/config-home/custom-capabilities.yaml"; do
    if [ ! -f "$f" ]; then
        err "Source file not found: ${f}"
        err "Run this script from the Yggdrasil repository root."
        exit 1
    fi
done

# ── Prompt to copy optional skills ──────────────────────────────────────────

# Resolved BEFORE the merge warning and any writes, so a declined or failed
# prompt never leaves a partial install and the warning reflects the answer.
COPY_SKILLS=true
if [ "$ASSUME_YES" != true ]; then
    if ! [ -t 0 ]; then
        err "Cannot prompt for skills: stdin is not a terminal (non-interactive run)."
        err "Re-run with --yes (or -y/--force) to install non-interactively."
        exit 1
    fi
    printf "${YELLOW}⚠️   Copy optional skills?${NC} [Y/n] "
    read -r REPLY
    case "$REPLY" in
        n|N) COPY_SKILLS=false ;;
        *) ;;
    esac
fi

if [ "$COPY_SKILLS" != true ]; then
    info "Skipping optional skills installation."
fi

# ── Check for existing files and prompt ─────────────────────────────────────

# DST_SKILLS is checked unconditionally: mandatory skills install there even
# when the optional-skills prompt is declined.
needs_prompt=false
for dir in "$DST_AGENTS" "$DST_COMMANDS" "$DST_SKILLS"; do
    if [ -d "$dir" ] && [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
        needs_prompt=true
    fi
done

if [ "$needs_prompt" = true ] && [ "$ASSUME_YES" != true ]; then
    warn "Target directories already contain files."
    printf "    Yggdrasil definitions will be cleanly replaced in:\n"
    printf "      %s\n" "$DST_AGENTS"
    printf "      %s\n" "$DST_COMMANDS"
    printf "      %s\n" "$DST_SKILLS"
    printf "    Same-named Yggdrasil files are overwritten in place with no backup\n"
    printf "    copies (your config directory's own version control is the recovery\n"
    printf "    surface); stale files from older Yggdrasil versions are removed; files\n"
    printf "    you added or modified yourself are preserved.\n"
    printf "${YELLOW}⚠️   Continue?${NC} [y/N] "

    # A bare `read` on closed stdin would abort abruptly under `set -e`.
    if ! [ -t 0 ]; then
        printf "\n"
        err "Cannot prompt: stdin is not a terminal (non-interactive run)."
        err "Re-run with --yes (or -y/--force) to install non-interactively."
        exit 1
    fi

    read -r REPLY
    case "$REPLY" in
        y|Y) ;;
        *)
            echo "Skipping installation."
            exit 0
            ;;
    esac
fi

# ── Safety guard: only write inside the yggdrasil namespace ─────────────────

# Logical paths are compared (symlinks not resolved), so stow/yadm-managed
# config dirs are accepted.
if [ -z "$DST_BASE" ] || [ -z "$DST_AGENTS" ] || [ -z "$DST_SKILLS" ] || [ -z "$DST_COMMANDS" ] || [ -z "$DST_CONFIG_HOME" ]; then
    err "Refusing to install: computed destination paths are empty."
    err "Check that HOME is set correctly (HOME=\"${HOME:-}\")."
    exit 1
fi

case "$DST_AGENTS" in
    "${DST_BASE}"/*/yggdrasil) ;;
    *) err "Refusing to install outside the yggdrasil namespace: ${DST_AGENTS}"; exit 1 ;;
esac
case "$DST_SKILLS" in
    "${DST_BASE}"/*/yggdrasil) ;;
    *) err "Refusing to install outside the yggdrasil namespace: ${DST_SKILLS}"; exit 1 ;;
esac
case "$DST_COMMANDS" in
    "${DST_BASE}"/commands/yggdrasil) ;;
    *) err "Refusing to install commands outside the expected location: ${DST_COMMANDS}"; exit 1 ;;
esac
case "$DST_CONFIG_HOME" in
    "${DST_BASE}"/yggdrasil) ;;
    *) err "Refusing to install outside the yggdrasil namespace: ${DST_CONFIG_HOME}"; exit 1 ;;
esac

# ── Reconcile: remove stale files from older installs ────────────────────────

# A destination file is a stale installer artifact — removable — iff its mapped
# repository path was ever shipped in HEAD-reachable history AND its content
# hash matches one of the blob hashes that path has had. Never-shipped paths and
# content-diverged files are user-owned and preserved. Deletion runs only
# inside the guarded namespace above, refuses symlinks, and prunes emptied
# parent directories up to (not including) the tree roots. Without usable
# history (tarball, curl-pipe, shallow clone) the reconcile degrades
# conservatively: agents/ and commands/ are checked against this run's install
# set only, and skills/ is left add-only.

RECONCILE_TMP="$(mktemp -d)" || { err "Could not create a temp directory."; exit 1; }
trap 'rm -rf "$RECONCILE_TMP"' EXIT

INCOMING_FILE="${RECONCILE_TMP}/incoming"
DEST_FILE="${RECONCILE_TMP}/destination"
CANDIDATE_FILE="${RECONCILE_TMP}/candidates"
NONSYM_FILE="${RECONCILE_TMP}/nonsymlink"
STALE_FILE="${RECONCILE_TMP}/stale"
HASH_INPUT="${RECONCILE_TMP}/hash-input"
HASHES_FILE="${RECONCILE_TMP}/hashes"
HISTORY_INDEX="${RECONCILE_TMP}/history-index"
SWEEP_FILE="${RECONCILE_TMP}/sweep"

# list_source_files <src-dir> <installed-prefix> — the installed-relative path
# of every file and symlink this run copies out of <src-dir>.
list_source_files() {
    local src_dir="$1" prefix="$2" f
    [ -d "$src_dir" ] || return 0
    find "$src_dir" \( -type f -o -type l \) -print | while IFS= read -r f; do
        printf '%s/%s\n' "$prefix" "${f#"$src_dir"/}"
    done
}

# The incoming set N: everything this run writes, as destination-relative
# paths. The generated capability inventory is a fixed member of N, so it is
# never a deletion candidate; custom-capabilities.yaml lives outside the
# managed trees and is never a candidate either.
{
    list_source_files "$SRC_AGENTS" "agents/yggdrasil"
    for feature in $MANDATORY_SKILL_DIRS; do
        list_source_files "${SRC_SKILLS}/${feature}" "skills/yggdrasil/${feature}"
    done
    if [ "$COPY_SKILLS" = true ]; then
        for src_dir in "${SRC_SKILLS}"/*/; do
            [ -d "$src_dir" ] || continue
            name=$(basename "$src_dir")
            case " $MANDATORY_SKILL_DIRS " in
                *" $name "*) continue ;;
            esac
            list_source_files "${SRC_SKILLS}/${name}" "skills/yggdrasil/${name}"
        done
    fi
    list_source_files "$SRC_COMMANDS" "commands/yggdrasil"
    printf '%s\n' "skills/yggdrasil/shared/capability-inventory/SKILL.md"
} | LC_ALL=C sort -u > "$INCOMING_FILE"

# History preflight: usable iff this is a git checkout with full (non-shallow)
# history. A shallow clone would reduce "ever shipped" to "currently shipped" —
# the unsafe live-check semantics — so it must fall back instead.
HISTORY_OK=false
if git -C "$SCRIPT_DIR" rev-parse --git-dir >/dev/null 2>&1; then
    is_shallow=$(git -C "$SCRIPT_DIR" rev-parse --is-shallow-repository 2>/dev/null || true)
    if [ "$is_shallow" = "false" ]; then
        HISTORY_OK=true
    fi
fi

if [ "$HISTORY_OK" != true ]; then
    warn "No usable git history (tarball, curl-pipe, or shallow clone)."
    warn "Stale cleanup is limited to agents/ and commands/ this run; skills are left add-only."
    warn "For full stale-file cleanup, run setup.sh from a complete clone of the repository."
fi

# Destination files: everything currently standing in the managed trees. In
# fallback mode skills/ is not enumerated at all (add-only).
{
    if [ -d "$DST_AGENTS" ]; then find "$DST_AGENTS" \( -type f -o -type l \) -print; fi
    if [ -d "$DST_COMMANDS" ]; then find "$DST_COMMANDS" \( -type f -o -type l \) -print; fi
    if [ "$HISTORY_OK" = true ] && [ -d "$DST_SKILLS" ]; then
        find "$DST_SKILLS" \( -type f -o -type l \) -print
    fi
} | while IFS= read -r dst_entry; do
    printf '%s\n' "${dst_entry#"$DST_BASE"/}"
done | LC_ALL=C sort -u > "$DEST_FILE"

LC_ALL=C comm -23 "$DEST_FILE" "$INCOMING_FILE" > "$CANDIDATE_FILE"

# Symlinked candidates are refused loudly and never deleted through. The
# candidate list is appended to by name so the loop's stdout stays free for
# the warning (warn() writes to stdout); the absolute twin of each kept
# candidate is collected in the same pass for the batched hash-object call.
: > "$NONSYM_FILE"
: > "$HASH_INPUT"
while IFS= read -r rel; do
    [ -n "$rel" ] || continue
    if [ -L "${DST_BASE:?}/${rel}" ]; then
        warn "Symlink at ${rel} left in place — refusing to delete through a link."
        continue
    fi
    printf '%s\n' "$rel" >> "$NONSYM_FILE"
    printf '%s/%s\n' "${DST_BASE:?}" "$rel" >> "$HASH_INPUT"
done < "$CANDIDATE_FILE"

: > "$STALE_FILE"
if [ "$HISTORY_OK" != true ]; then
    cp "$NONSYM_FILE" "$STALE_FILE"
elif [ -s "$NONSYM_FILE" ]; then
    # Complete ever-shipped index: every (repo path, blob hash) pair that any
    # HEAD-reachable tree held. A single `git rev-list --objects HEAD` pass is
    # NOT sufficient — it prints each object under exactly one name, so a blob
    # that survives at a renamed path loses its retired-path pairs. Walking
    # every commit's full tree is complete by construction.
    if git -C "$SCRIPT_DIR" rev-list HEAD | while IFS= read -r commit; do
            git -C "$SCRIPT_DIR" ls-tree -r "$commit"
        done | awk -F'\t' '{ split($1, m, " "); if (m[2] == "blob") print $2 " " m[3] }' \
           | LC_ALL=C sort -u > "$HISTORY_INDEX"; then
        if git -C "$SCRIPT_DIR" hash-object --stdin-paths < "$HASH_INPUT" > "$HASHES_FILE" 2>/dev/null; then
            paste "$NONSYM_FILE" "$HASHES_FILE" | while IFS=$'\t' read -r rel sha; do
                repo_path=""
                case "$rel" in
                    agents/yggdrasil/*)   repo_path="agents/${rel#agents/yggdrasil/}" ;;
                    skills/yggdrasil/*)   repo_path="skills/${rel#skills/yggdrasil/}" ;;
                    commands/yggdrasil/*) repo_path="$rel" ;;
                esac
                if [ -n "$repo_path" ] && grep -qxF "${repo_path} ${sha}" "$HISTORY_INDEX"; then
                    printf '%s\n' "$rel"
                fi
            done > "$STALE_FILE"
        else
            warn "Could not hash destination files; leaving every extra file in place."
        fi
    else
        warn "Could not read the repository's git history; leaving every extra file in place."
    fi
fi

candidate_count=$(grep -c . "$NONSYM_FILE" 2>/dev/null || true)
stale_count=$(grep -c . "$STALE_FILE" 2>/dev/null || true)

# Legacy installer backups: `*.bak.<epoch>` files minted by pre-clean-replace
# versions of this script, in the only two trees those versions wrote them to.
# Non-epoch suffixes and epoch-shaped files elsewhere are user-owned and kept.
: > "$SWEEP_FILE"
if [ -d "$DST_AGENTS" ]; then
    find "$DST_AGENTS" -type f -name '*.bak.[0-9]*' -print >> "$SWEEP_FILE" || true
fi
if [ -d "$DST_COMMANDS" ]; then
    find "$DST_COMMANDS" -type f -name '*.bak.[0-9]*' -print >> "$SWEEP_FILE" || true
fi

if [ "$DRY_RUN" = true ]; then
    while IFS= read -r rel; do
        [ -n "$rel" ] || continue
        printf 'Would remove stale %s\n' "$rel"
    done < "$STALE_FILE"
    while IFS= read -r swept; do
        [ -n "$swept" ] || continue
        printf 'Would remove stale backup %s\n' "$swept"
    done < "$SWEEP_FILE"
    ok "Dry run complete — nothing was changed."
    exit 0
fi

# remove_stale <installed-relative-path> — guarded single-file removal plus
# pruning of the parent directories its removal emptied, up to (not
# including) the tree root.
remove_stale() {
    local rel="$1" full dir root
    [ -n "$rel" ] || return 0
    [ -n "${rel##*/}" ] || { warn "Refusing to remove a path with an empty name: ${rel}"; return 0; }
    case "$rel" in
        agents/yggdrasil/*)   root="$DST_AGENTS" ;;
        skills/yggdrasil/*)   root="$DST_SKILLS" ;;
        commands/yggdrasil/*) root="$DST_COMMANDS" ;;
        *)
            warn "Refusing to remove a path outside the managed trees: ${rel}"
            return 0
            ;;
    esac
    full="${DST_BASE:?}/${rel}"
    info "Removing stale ${rel}"
    rm -rf "${full:?}"
    dir="$(dirname "$full")"
    while [ -d "$dir" ] && [ "$dir" != "$root" ]; do
        if [ -n "$(ls -A "$dir" 2>/dev/null)" ]; then
            break
        fi
        rmdir "$dir" 2>/dev/null || break
        dir="$(dirname "$dir")"
    done
}

while IFS= read -r rel; do
    remove_stale "$rel"
done < "$STALE_FILE"

while IFS= read -r swept; do
    [ -n "$swept" ] || continue
    info "Removing stale backup ${swept}"
    rm -f "${swept:?}"
done < "$SWEEP_FILE"

if [ "$candidate_count" -gt 0 ]; then
    kept_count=$((candidate_count - stale_count))
    info "Reconcile: removed ${stale_count} stale installer file(s), kept ${kept_count} user file(s)."
fi

# ── Install agents ──────────────────────────────────────────────────────────

info "Creating agents directory…"
mkdir -p "$DST_AGENTS"

info "Copying agents to ${DST_AGENTS}…"
cp -R "${SRC_AGENTS}/." "$DST_AGENTS/"
ok "Agents installed."

# ── Install mandatory skills (unconditional) ────────────────────────────────

info "Copying mandatory skills to ${DST_SKILLS}…"
for feature in $MANDATORY_SKILL_DIRS; do
    mkdir -p "${DST_SKILLS}/${feature}"
    cp -R "${SRC_SKILLS}/${feature}/." "${DST_SKILLS}/${feature}/"
done

ok "Mandatory skills installed."

if [ "$COPY_SKILLS" != true ]; then
    warn "Note: the mandatory skills (research/, memories/, deliberation/, engineering/, architecture/, tdd/)"
    warn "install regardless of your answer — Odin's workflows and the commands depend on them."
fi

# ── Install optional skills ─────────────────────────────────────────────────

if [ "$COPY_SKILLS" = true ]; then
    info "Copying optional skills to ${DST_SKILLS}…"
    for src_dir in "${SRC_SKILLS}"/*/; do
        [ -d "$src_dir" ] || continue
        name=$(basename "$src_dir")
        case " $MANDATORY_SKILL_DIRS " in
            *" $name "*) continue ;;   # already installed above
        esac
        mkdir -p "${DST_SKILLS}/${name}"
        cp -R "${src_dir}." "${DST_SKILLS}/${name}/"
    done
    ok "Optional skills installed."
fi

# ── Install commands ────────────────────────────────────────────────────────

info "Creating commands directory…"
mkdir -p "$DST_COMMANDS"

info "Copying commands to ${DST_COMMANDS}…"
cp -R "${SRC_COMMANDS}/." "$DST_COMMANDS/"
ok "Commands installed."

# ── Install generator and custom-capabilities scaffold ──────────────────────

info "Creating config home directory…"
mkdir -p "$DST_CONFIG_HOME"

info "Installing capability generator…"
cp "$SRC_GENERATOR" "$DST_GENERATOR"
chmod +x "$DST_GENERATOR"
ok "Generator installed to ${DST_GENERATOR}."

# First install only — never overwrite the user's custom tool grants.
if [ ! -f "$DST_CUSTOM_CAPS" ]; then
    info "Creating custom-capabilities scaffold…"
    cp "${SCRIPT_DIR}/config-home/custom-capabilities.yaml" "$DST_CUSTOM_CAPS"
    ok "Custom capabilities scaffold created at ${DST_CUSTOM_CAPS}."
else
    ok "Custom capabilities file already exists (preserved: ${DST_CUSTOM_CAPS})."
fi

# ── Regenerate the capability mirror ────────────────────────────────────────

# Runs on every install so the inventory reflects this upgrade and any custom
# capabilities. Failure is fatal — a missing inventory silently breaks planning.
info "Regenerating capability mirror…"
if "$DST_GENERATOR" --config-base "$DST_BASE" >/dev/null 2>&1; then
    ok "Capability mirror regenerated."
else
    err "Failed to regenerate capability mirror (skills were installed but inventory could not be created)."
    err "Run manually to diagnose: ${DST_GENERATOR} --config-base ${DST_BASE}"
    exit 1
fi

# ── Summary ─────────────────────────────────────────────────────────────────

printf "\n"
ok "Yggdrasil setup complete!"
printf "    Agents → %s\n" "$DST_AGENTS"
printf "    Commands → %s\n" "$DST_COMMANDS"
if [ "$COPY_SKILLS" = true ]; then
    printf "    Skills → %s\n" "$DST_SKILLS"
else
    printf "    Skills → %s (mandatory only; optional skipped)\n" "$DST_SKILLS"
fi
printf "    Config home → %s\n" "$DST_CONFIG_HOME"
printf "    Generator → ${DST_GENERATOR}\n"
