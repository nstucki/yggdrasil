# Scripts — Generators and Validation

This directory contains the agent generators, validation tools, and supporting scripts for Yggdrasil.

The generated agent definitions use the **native opencode v2 format** — `permissions` rule arrays instead of v1 `permission` maps, and path-derived agent IDs (`yggdrasil/<slug>`, from the nested install layout `agents/yggdrasil/`) — and therefore require **opencode v2 or later**.

## Generators

### Odin Agent Generator

**Script:** `generate-odin-agents.sh`

Generates the three Odin agent files (autonomous, guided, interactive) from shared and mode-specific templates.

**Templates:**
- `odin-generator/preamble.template.md` — Frontmatter and title (with `{{MODE_TITLE}}` and `{{DESCRIPTION}}` substitution)
- `odin-generator/shared-body.template.md` — Shared orchestration content (Responsibilities, Boundaries, Conventions, Planning, Workflows, Execution, Review & Quality Gates)
- `odin-generator/communication-policy-{mode}.fragment.md` — Mode-specific Communication Policy (one per mode: autonomous, guided, interactive)

**Usage:**
```bash
# Regenerate all three Odin agents
./generate-odin-agents.sh

# Regenerate one mode
./generate-odin-agents.sh --mode autonomous

# Print to stdout (for testing)
./generate-odin-agents.sh --print
./generate-odin-agents.sh --mode guided --print
```

**Output:** `agents/odin-autonomous.md`, `agents/odin-guided.md`, `agents/odin-interactive.md`

### Subagent Generator

**Script:** `generate-subagents.sh`

Generates the five subagent files (bragi, brokk, heimdall, kvasir, mimir) from per-agent templates and shared fragments.

**Templates:**
- `subagent-generator/{agent}.template.md` — Agent-specific definition (frontmatter, Role, Responsibilities, Boundaries, Role Discipline — one per agent)
- `subagent-generator/workspace.fragment.md` — Shared Yggdrasil Workspace section (used by all five agents, including Brokk)
- `subagent-generator/tooling.fragment.md` — Shared Workfile tooling section (used by the four Workfile authors: bragi, heimdall, kvasir, mimir — Brokk reads Workfiles but does not write them)
- `subagent-generator/memory.fragment.md` — Shared Yggdrasil Memory section (used by all five agents)
- `subagent-generator/{agent}.workflow.template.md` — Per-agent Workflow section, appended as each document's tail (one per agent)

**Usage:**
```bash
# Regenerate all five subagents
./generate-subagents.sh

# Regenerate one agent
./generate-subagents.sh --agent mimir

# Print to stdout (for testing)
./generate-subagents.sh --print
./generate-subagents.sh --agent brokk --print
```

**Output:** `agents/bragi.md`, `agents/brokk.md`, `agents/heimdall.md`, `agents/kvasir.md`, `agents/mimir.md`

## Validation and Testing

### Main Validator

**Script:** `validate.sh`

Read-only structural validator that performs twelve checks:

1. **Frontmatter parse** — Agent and skill files have well-formed YAML frontmatter; agents are opencode v2-native (`description` required, explicit `mode`, a non-empty `permissions` rule array, no deprecated v1 keys such as `name`, `temperature`, or `permission`); Odin `subagent` rules must reference namespaced `yggdrasil/…` IDs; skills keep `name` + `description`
2. **Required skill sections** — Skills contain the 5 required sections in correct order
3. **Slug/name match** — Skill `name:` field matches its directory slug
4. **Agent freshness** — All 8 agent files match regenerated output (byte-identical)
5. **Subagent isolation** — Subagent prompts and skills don't reference other agents by name
6. **Capability mirror** — Skill descriptions don't leak agent names; repo scaffold is empty
7. **Invariant markers (Odin doctrine, verdict block, forbidden grammar)** — Odin agent files contain invariant orchestration markers; the fenced `yggdrasil-verdict` block grammar is pinned in the Heimdall workflow template (its single definition site); and the forbidden internal-verdict grammar literals — read at run time from `scripts/forbidden-grammar.list`, their single source — must stay absent from the generator sources, the generated agents, and every skill file
8. **Command files** — Command definitions have valid frontmatter (`agent` pinned to exactly `yggdrasil/odin-interactive`, `subagent: false`, no deprecated `subtask` key) and a non-empty template body
9. **Mandatory-skill isolation** — No skill under a mandatory feature directory references the slug of a skill that ships only with an optional agent bundle
10. **No license texts under skills/** — license files live in the repo-root `LICENSES/` directory, which `setup.sh` never copies
11. **Odin permission property** — the Odin preamble keeps its deny-all first rule, and no file-action (`read`/`edit`/`glob`/`grep`/`write`) rule with effect `allow` or `ask` may appear in the preamble template or in any generated Odin file: the orchestrator holds no file tools by design, so any such rule — any resource, allow or `ask` alike — fails, and the empty file-tool surface cannot silently reappear or widen
12. **Memory entry-schema divergence guard** — the memory-curation skill's two ```yaml schema blocks are both structurally required and must be identical; a missing or extra block, an unterminated fence, or any difference between the two copies fails

**Usage:**
```bash
./validate.sh
```

**Exit code:** 0 if all checks pass, non-zero if any fail.

### One-shot Regeneration + Validation

**Script:** `regenerate-and-verify.sh`

Regenerates all eight agent files in place (the three Odin agents via `generate-odin-agents.sh`, the five subagents via `generate-subagents.sh`), then runs the full local suite (`verify.sh`) unmodified, reporting a single pass/fail result. This is the repo's only mutating convenience script besides the two generators themselves. The generators are deterministic (`LC_ALL=C`), so on an already-fresh tree the run refreshes nothing and reports success.

**Usage:**
```bash
./regenerate-and-verify.sh
```

**Exit code:** 0 if all outputs were refreshed and every check passed; 1 if a generator or check failed; 2 on unexpected arguments (the entrypoint takes no options).

### Smoke Tests

Supplementary tests that verify generator parity and installer behavior in isolation (useful for CI/pre-commit integration).

**Odin Generator Smoke Test:** `ci-smoke-odin-generator.sh`
- Regenerates all three Odin agents into a temp directory
- Asserts byte-identity with committed versions
- Useful for CI pipelines or pre-commit hooks

**Subagent Generator Smoke Test:** `ci-smoke-subagent-generator.sh`
- Regenerates all five subagents into a temp directory
- Asserts byte-identity with committed versions
- Useful for CI pipelines or pre-commit hooks

**Installer Smoke Test:** `ci-smoke-setup.sh`
- Runs `setup.sh` for real against throwaway config bases (`mktemp -d`)
- Pins the clean-replace installer semantics: untouched artifacts at retired paths are deleted (ownership decided from the checkout's git history, with content-hash verification and a conservative fallback when history is unusable), user-added and content-diverged files are preserved, no `.bak` backups are minted, and legacy `.bak.<epoch>` backups are swept from the two trees that minted them

**Usage:**
```bash
./ci-smoke-odin-generator.sh
./ci-smoke-subagent-generator.sh
./ci-smoke-setup.sh
```

All exit with code 0 on success, non-zero on failure.

## Workflow: Editing Generated Files

**Rule:** All files under `agents/` are generated. Never edit them directly.

### To modify an Odin agent:

1. Identify which template/fragment to edit:
    - Frontmatter/title changes → `odin-generator/preamble.template.md`
    - Shared content (Responsibilities, Boundaries, Conventions, Planning, Workflows, Execution, Review) → `odin-generator/shared-body.template.md`
    - Mode-specific Communication Policy → `odin-generator/communication-policy-{mode}.fragment.md`

2. Edit the template/fragment

3. Regenerate:
   ```bash
   ./generate-odin-agents.sh
   ```

4. Verify parity:
   ```bash
   ./validate.sh
   ```
   (Check 4 must pass)

5. Commit the template/fragment changes (not the generated `agents/odin-*.md` files)

### To modify a subagent:

1. Identify which template/fragment to edit:
      - Agent-specific content → `subagent-generator/{agent}.template.md` (frontmatter, Role, Responsibilities, Boundaries, Role Discipline)
      - Agent-specific Workflow section → `subagent-generator/{agent}.workflow.template.md` (the document's tail)
      - Shared Yggdrasil Workspace section → `subagent-generator/workspace.fragment.md` (affects all five agents)
      - Shared Workfile tooling section → `subagent-generator/tooling.fragment.md` (affects the four Workfile authors: bragi, heimdall, kvasir, mimir)
      - Shared Yggdrasil Memory section → `subagent-generator/memory.fragment.md` (affects all five agents)

2. Edit the template/fragment

3. Regenerate:
   ```bash
   ./generate-subagents.sh
   ```

4. Verify parity:
   ```bash
   ./validate.sh
   ```
   (Check 4 must pass)

5. Commit the template/fragment changes (not the generated `agents/{agent}.md` files)

## Generator Implementation Details

Both generators are pure concatenation scripts:

- **Odin:** `preamble.template.md` (with sed substitution) + newline + `shared-body.template.md` + newline + `communication-policy-{mode}.fragment.md`
- **Subagents:** `{agent}.template.md` + newline + `workspace.fragment.md` (all five agents, including brokk) + (newline + `tooling.fragment.md` for the Workfile authors — bragi, heimdall, kvasir, mimir) + newline + `memory.fragment.md` + newline + `{agent}.workflow.template.md` (each agent's own workflow tail; see `generate-subagents.sh:101-122`)

No complex logic — just `cat` and `sed`. This makes the generators transparent and the parity checks deterministic.

## Capability Inventory Generator

**Script:** `../config-home/generate-capabilities.sh` (not in this directory)

Generates the dynamic capability-inventory skill (a separate system from the agent generators). Unlike the scripts here, it is **install-side**: `setup.sh` copies it to `$CONFIG_BASE/yggdrasil/` and it runs against the installed layout, not the repo. It lives in `config-home/` together with the `custom-capabilities.yaml` scaffold — both are payload for the installed config home. See the main README.

---

*For more information on the agent definitions and orchestration patterns, see the main README.md.*
