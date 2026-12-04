# Yggdrasil — The Norse Pantheon of AI Agents

> *From the roots of knowledge to the heights of creation, the world-tree connects all realms — and so too does Yggdrasil unite a pantheon of specialized agents, each embodying a god of old.*

---

![Yggdrasil — The World-Tree](./images/yggdrasil.png)

## What Is Yggdrasil?

**Yggdrasil** is a configuration framework for [OpenCode](https://github.com/sst/opencode) that provides a pantheon of six specialized, role-defined AI agents for orchestrated software development. It is not a standalone application — `setup.sh` installs agent definitions, skills, and commands into your OpenCode configuration (`~/.config/opencode/`).

The name is drawn from the immense ash tree of Norse mythology at the center of the cosmos, whose roots and branches connect the nine realms — with the Well of Wisdom, Mímisbrunnr, at its base.

## Why Use It

- **Orchestrated, not single-agent.** A complete task lifecycle — research, strategy, implementation, review — handled by specialists rather than one generalist.
- **Review built in.** Every Brokk (implementer) output is reviewed by Heimdall before it is considered final. No agent reviews its own output.
- **A Final Review Gate** validates the assembled Deliverable against your original request before anything reaches you.
- **Persistent knowledge base.** A source-cited Yggdrasil Memory (`.yggdrasil-memory/`) persists findings across task lifecycles.
- **Extensible.** Grant custom tools and MCPs to any specialist; add `odin-*` skills. Curated starter skills ship by default and are meant to be adapted.

## The Pantheon

| Agent | Myth-identity | Role | Domain |
| ----- | ------------- | ---- | ------ |
| **Odin** | The All-Father | Orchestrator | Receives the objective, devises the workflow, delegates. Never implements, researches, or reviews directly. |
| **Mimir** | Well-Keeper of Mímisbrunnr | Researcher | Explores codebases, reads docs, gathers context. Illuminates; does not decide or implement. |
| **Bragi** | The Skald | Communicator | Advises on communication strategy, drafts and presents information, provides the multi-persona Deliberation Council for high-stakes decisions. |
| **Kvasir** | The Wise Counselor | Strategic Advisor | Synthesizes context into plans; decomposition, risk, approach. Consulted proactively by Odin. |
| **Brokk** | The Smith | Implementer | Transforms requirements into concrete Artifacts: code, docs, tests, config. Has write access. |
| **Heimdall** | The Watchman | Reviewer | Independently validates quality, correctness, completeness. Never implements fixes. |

Odin operates in three modes, adapting his autonomy to the task:

| Mode | Role |
| ------ | ------ |
| **Autonomous** | Self-directed execution with no user interaction. Odin makes reasonable assumptions and drives the full workflow independently. |
| **Guided** | Gathers initial requirements directly, then proceeds autonomously once the objective is clear. May task Bragi for advice on structuring the conversation. |
| **Interactive** | Collaborates with the user directly, involving them when decisions or clarifications are needed. Tasks Bragi for advice on framing and presentation. |

### The Pantheon — in myth

#### Odin — The All-Father

> *Odin sacrificed his eye at Mimir's well for a drink of wisdom. He hung nine nights on Yggdrasil, pierced by his own spear, to unlock the secrets of the runes. He leads the Einherjar and surveys all from Hliðskjálf, his high seat.*

#### Mimir — The Well-Keeper

> *Mimir is the guardian of Mímisbrunnr, the Well of Wisdom at the roots of Yggdrasil. He drinks from the well each day and possesses knowledge of all things — past, present, and future. Odin himself gave an eye for a single draught from that well.*

#### Bragi — The Skald

> *Bragi is the god of poetry and eloquence. He is renowned for his wisdom, his command of the spoken word, and his ability to weave meaning from speech. As the skalds of old shaped tales from raw events, Bragi shapes understanding from raw intent.*

#### Kvasir — The Wise Counselor

> *Kvasir was the wisest of all beings, created by the gods as a token of peace after the Æsir–Vanir war. He wandered the world, advising and teaching, sharing his wisdom freely with all who sought it. His blood was used to brew the Mead of Poetry — a drink that grants eloquence and wisdom to those who taste it.*

#### Brokk — The Smith

> *Brokk is a master dwarf smith of unmatched skill. With his brother Eitri, he forged Mjölnir (Thor's hammer), Draupnir (Odin's golden ring), and Gullinbursti (Freyr's golden boar) — treasures that shaped the fate of gods and giants alike.*

#### Heimdall — The Watchman

> *Heimdall is the ever-vigilant guardian of Bifröst, the rainbow bridge to Asgard. He sees and hears everything — his senses are so keen he can hear grass grow and see to the ends of the world. He stands watch, sounding Gjallarhorn when danger approaches.*

## How It Works

The lifecycle flows through the pantheon: **Odin** receives the objective and determines the path; **Bragi** advises on communication, **Kvasir** on strategy and decomposition; **Mimir** researches and gathers context; **Brokk** implements; **Heimdall** reviews; and **Odin** evaluates the outcome and decides next steps.

Odin selects among several established orchestration patterns depending on the task — from a simple *Research → Report* to the standard *Research → Implement → Review* to fuller flows that bring Kvasir's counsel to bear on complex, high-stakes work. Odin also packages five complete workflows that are invoked whole rather than composed step by step: the **Deliberation Council**, deep **Research**, **Architecture** — an arc42 document recording what a system is or deciding what it should become — **TDD** — a bounded change implemented test-first and landed as reviewed commits — and **Software Engineering** — optional requirements analysis and architecture, then a TDD stage — reviewed test-driven work packages, committed only after review. Every plan ends at a Final Review Gate, where Heimdall validates the assembled Deliverable against your original request before it reaches you.

Patterns can be combined, repeated, or reordered as the task demands — for example, multiple research → implement → review rounds within a single task.

## Quick Start

1. **Install** — from the repo root:

   ```bash
   ./setup.sh
   ```

   (Use `./setup.sh -y` for non-interactive installs. See [Installation](#installation) for custom paths and upgrades.)

2. **Open a project** — in your terminal, `cd` into any project you want Yggdrasil to work on. OpenCode uses the current directory as its session workspace. Restart OpenCode (or start a new session) and the six agents appear in your agent selector under the `yggdrasil/` namespace (e.g. `yggdrasil/odin-interactive`).

3. **Switch to Odin and make a request.** For example, switch to the **`yggdrasil/odin-interactive`** agent and say:

   > *"Refactor the authentication middleware in this project. Start by researching the current structure, then propose an approach before implementing."*

   This exercises the full lifecycle: research → advise → implement → review. Odin also runs in Guided or Autonomous mode — see [The Pantheon](#the-pantheon).

## Installation

### Prerequisites

- [OpenCode](https://github.com/sst/opencode) **v2 or later** installed and configured (requires `~/.config/opencode/`). The shipped agent, command, and permission definitions use the **native opencode v2 format** (path-derived agent IDs, `permissions` rule arrays) — an opencode v1 binary cannot load them.

### Install

```bash
./setup.sh
```

You'll be prompted for two choices: whether to copy the curated optional skills (default: yes), and whether to proceed when the target directories already contain files (default: skip). The install is a clean replacement: same-named Yggdrasil files are overwritten in place with no backup copies (your config directory's own version control is the recovery surface), stale files left behind by older Yggdrasil versions are removed automatically, and files you added or modified yourself are preserved. Pass `-y` to skip both prompts for CI or `curl ... | bash` installs, or `--dry-run` to list what an install would remove without changing anything.

**What gets installed:**

*Copied from the repo:*

- **Agents** → `~/.config/opencode/agents/yggdrasil/`
- **Commands** → `~/.config/opencode/commands/yggdrasil/`
- **Capability generator** → `~/.config/opencode/yggdrasil/generate-capabilities.sh`

*Created once, preserved on upgrades:*

- **Custom-capabilities scaffold** → `~/.config/opencode/yggdrasil/custom-capabilities.yaml` (first install only; never overwritten on upgrades)

*Generated at install time (not repo-committed):*

- **Capability inventory** → `~/.config/opencode/skills/yggdrasil/shared/capability-inventory/SKILL.md` (regenerated automatically on every install)

**Skills installed:**

Required (always installed, regardless of the prompt — Odin's workflow and Yggdrasil Memory mechanisms depend on them):

- **Memory skills** (`odin-memory-system`, `brokk-memory-curation`) → `~/.config/opencode/skills/yggdrasil/memories/`
- **Deliberation skills** (`odin-deliberation-council` and the six `bragi-council-deliberation-*` perspective skills) → `~/.config/opencode/skills/yggdrasil/deliberation/`
- **Research skills** (`odin-research-workflow`, `kvasir-research-decomposition`, `mimir-research-convention`, `heimdall-research-review`, `bragi-research-report`) → `~/.config/opencode/skills/yggdrasil/research/`
- **Architecture skills** (`odin-architecture-workflow`, `mimir-architecture-context`, `kvasir-software-architecture`, `heimdall-architecture-review`, `brokk-architecture-persistence`) → `~/.config/opencode/skills/yggdrasil/architecture/`
- **Engineering skills** (`odin-engineering-workflow`, `bragi-business-analysis`) → `~/.config/opencode/skills/yggdrasil/engineering/`
- **TDD skills** (`odin-tdd-workflow`, `mimir-tdd-context`, `kvasir-tdd-planning`, `brokk-test-driven-development`, `brokk-tdd-commit`, `heimdall-tdd-review`) → `~/.config/opencode/skills/yggdrasil/tdd/`

Optional (the curated starter skills, installed only if accepted at the prompt):

- **Optional skills** → `~/.config/opencode/skills/yggdrasil/<agent>/` subdirectories (see [Optional Skills](#optional-skills) below)

### Advanced installation

#### Custom Installation Path

By default, everything installs to `~/.config/opencode/`. To use a different location, set `OPENCODE_CONFIG_BASE` as an environment variable or use the `-c`/`--config-base` CLI flag:

```bash
# Environment variable
OPENCODE_CONFIG_BASE=/custom/path ./setup.sh -y

# CLI flag (takes precedence)
./setup.sh -c /custom/path -y
```

The path supports `~` expansion (e.g., `~/my-opencode-config`).

#### Optional Skills

Yggdrasil ships with a curated set of optional skills. **These are starting points, not prescriptions** — each is a Markdown file installed into the respective agent subdirectory under the installed `skills/yggdrasil/` tree. Review, modify, and extend them to match your team's workflows. Remove what you don't need, adjust what you do, and add your own. (Installed only if you accept the "Copy optional skills?" prompt at install time.)

**Directory structure:**

```text
~/.config/opencode/skills/yggdrasil/
├── research/                          # Mandatory skills
│   ├── odin-research-workflow/
│   ├── kvasir-research-decomposition/
│   ├── mimir-research-convention/
│   ├── heimdall-research-review/
│   └── bragi-research-report/
├── memories/                          # Mandatory skills
│   ├── odin-memory-system/
│   └── brokk-memory-curation/
├── deliberation/                      # Mandatory skills
│   ├── odin-deliberation-council/
│   ├── bragi-council-deliberation-foundations/
│   ├── bragi-council-deliberation-systems/
│   ├── bragi-council-deliberation-adversary/
│   ├── bragi-council-deliberation-pragmatist/
│   ├── bragi-council-deliberation-humanist/
│   └── bragi-council-deliberation-herald/
├── architecture/                      # Mandatory skills
│   ├── odin-architecture-workflow/
│   ├── mimir-architecture-context/
│   ├── kvasir-software-architecture/
│   ├── heimdall-architecture-review/
│   └── brokk-architecture-persistence/
├── engineering/                       # Mandatory skills
│   ├── odin-engineering-workflow/
│   └── bragi-business-analysis/
├── tdd/                               # Mandatory skills
│   ├── odin-tdd-workflow/
│   ├── mimir-tdd-context/
│   ├── kvasir-tdd-planning/
│   ├── brokk-test-driven-development/
│   ├── brokk-tdd-commit/
│   └── heimdall-tdd-review/
├── bragi/                             # Optional skills (if accepted at install)
│   ├── bragi-presentation-structuring/
│   ├── bragi-question-formulation/
│   └── bragi-tradeoff-communication/
├── brokk/                             # Optional skills (if accepted at install)
│   ├── brokk-documentation-writing/
│   ├── brokk-git-usage/
│   ├── brokk-software-engineering/
│   └── brokk-system-prompts/
├── heimdall/                          # Optional skills (if accepted at install)
│   ├── heimdall-design-review/
│   ├── heimdall-documentation-review/
│   ├── heimdall-implementation-review/
│   └── heimdall-system-prompt-review/
├── kvasir/                            # Optional skills (if accepted at install)
│   ├── kvasir-approach-evaluation/
│   ├── kvasir-risk-assessment/
│   └── kvasir-task-decomposition/
└── mimir/                             # Optional skills (if accepted at install)
    ├── mimir-architecture-visualization/
    ├── mimir-codebase-analysis/
    └── mimir-security-analysis/
```

**Available optional skills by agent:**

- **Bragi:** Presentation structuring, Question formulation, Trade-off communication
- **Brokk:** Documentation writing, Git usage, Software engineering, System prompts
- **Heimdall:** Design review, Documentation review, Implementation review, System prompt review
- **Kvasir:** Approach evaluation, Risk assessment, Task decomposition
- **Mimir:** Architecture visualization, Codebase analysis, Security analysis

## Commands

Commands are **macros for user requests to Odin** — equivalent to stating the same request in natural language. Natural-language invocation remains fully valid; commands are shortcuts, not the only door. This ensures commands always flow through the full orchestration pipeline with proper review gates — never bypassing specialist review.

Yggdrasil provides nine globally-installed slash-commands, available in every project once installed:

- **`/yggdrasil/deliberate <question>`** — Run the Deliberation Council: multiple perspective lenses analyze the question in parallel, synthesize the competing arguments, and deliver a reasoned conclusion. Multi-specialist workflow; expect to wait.
- **`/yggdrasil/research <topic>`** — Conduct deep research: decompose the question into single-question research streams, investigate them in parallel with scoped reviews, and deliver a concise, visualization-forward, question-targeted report. Audience/depth wishes stated in the topic are honored (free-form); a documented default applies when none is given. Adaptive multi-specialist workflow; expect to wait.
- **`/yggdrasil/architect <request>`** — Run the Architecture workflow: produce an arc42-structured architecture document of the system or of a stated objective, with a decision record for each structurally significant decision. Structural context is gathered when it is not already established, the document is drafted, and after a ratification checkpoint it is persisted into `docs/architecture/` by default — one folder per arc42 section, created when none exists and merged into when one does. Multi-specialist workflow; expect to wait.
- **`/yggdrasil/tdd <objective>`** — Run the TDD workflow: implement a bounded change test-first and land it as reviewed commits. Behavioral context and an executed baseline are gathered when not already established; a plan fixes the work package, the execution shape, and the commit plan, and pauses at a checkpoint for your steering; each package runs red → green → refactor and is reviewed while still uncommitted; a fresh commit session records each planned batch only after every gating review passes. Multi-specialist workflow; expect to wait.
- **`/yggdrasil/engineer <objective>`** — Run the Software Engineering workflow: optional business analysis and an arc42-structured architecture decision — the Architecture workflow run to completion as a stage, ratifying and persisting within it — then the TDD workflow run as a stage: reviewed work packages, each commit issued only after its review passes. A plan checkpoint shows you the packages, the commit plan, and the architecture decisions before implementation begins. Multi-specialist workflow; expect to wait.
- **`/yggdrasil/remember [topic]`** — Promote reviewed findings to the project knowledge base. Runs the reviewed promotion pipeline (orchestrated, not an instant write). The only way promotion is initiated; never automatic at task wrap-up.
- **`/yggdrasil/dream [scope]`** — Consolidate and audit the knowledge base for duplicates, contradictions, and staleness. Orchestrated maintenance; may prune by judgment but never silently performs a forget.
- **`/yggdrasil/forget <scope>`** — Delete entries from the knowledge base. Destructive and always confirmed before dispatch; invocation is intent, not confirmation. Working-tree only; full wipe requires a second confirmation.
- **`/yggdrasil/cleanup <scope>`** — Delete stale task directories from the transient Yggdrasil Workspace. Destructive and always confirmed before dispatch: candidates are listed with identifying details, the user explicitly confirms the exact directories, exactly the confirmed scope is deleted, and the removal is scope-reviewed. Invocation is intent, not confirmation; the current task's own directory is never a default candidate.

Each command routes through the full orchestration pipeline — reviewed at every stage, never an instant or unreviewed write.

## Memory System

Yggdrasil maintains a **persistent knowledge base** at `.yggdrasil-memory/`, rooted at the session working directory — recommended to be git-tracked — distinct from the transient, gitignored Yggdrasil Workspace (`.yggdrasil-workspace/`).

**Why they're separate:**

- **`.yggdrasil-workspace/`** — Transient Workfiles (research notes, drafts, intermediate outputs, review verdicts). Gitignored. Deleted between sessions. Task-scoped and ephemeral.
- **`.yggdrasil-memory/`** — Persistent knowledge base (verified findings, decisions, hard-won insights). Git-tracked. Survives between sessions and projects. Curated and long-lived.

This separation ensures that valuable, verified findings persist and accumulate across projects, while task-specific work doesn't clutter the knowledge base or version control.

**What it contains:** verified facts with file/line citations, decisions and rationale, and hard-won findings (root causes, dependency quirks, performance characteristics). Not task narratives, review verdicts, transient state, or anything reproducible in seconds by reading one file.

Yggdrasil Memory is maintained through the three [commands](#commands) above, each routed through the full reviewed orchestration pipeline — never an instant, unreviewed write. If a project has no `.yggdrasil-memory/` directory, the commands offer to establish it (scaffolded from canonical templates in the `brokk-memory-curation` skill). By default the knowledge base is git-tracked, so git history provides an audit trail and a recovery net for destructive operations.

**Typical Yggdrasil Memory workflow:**

1. **Run a research task** — e.g., `/yggdrasil/research "How does the authentication system work?"` — and Heimdall reviews the findings.
2. **Promote valuable findings** — if the findings are broadly useful (not task-specific), run `/yggdrasil/remember "authentication system"` to promote them to the knowledge base. The findings are reviewed again before promotion.
3. **Consolidate periodically** — run `/yggdrasil/dream` to audit the knowledge base for duplicates, contradictions, and staleness. This is maintenance, not deletion — the dream workflow identifies issues and suggests consolidation, but never silently removes entries.
4. **Remove outdated entries** — run `/yggdrasil/forget "old-finding-topic"` to delete entries that are no longer accurate or relevant. This is destructive and always confirmed before dispatch.

The full Yggdrasil Memory convention — promotion pipeline, dream consolidation, forget deletion, and the Recall mechanism — is governed by the same orchestration rules that shape every task: every write is reviewed, every deletion is confirmed, and nothing enters Yggdrasil Memory without a vetted pipeline. The orchestration doctrine for the three command-triggered operations lives in the **[`skills/memories/odin-memory-system/SKILL.md`](./skills/memories/odin-memory-system/SKILL.md)** skill; the canonical entry-schema template lives in **[`skills/memories/brokk-memory-curation/SKILL.md`](./skills/memories/brokk-memory-curation/SKILL.md)**.

## Extending Yggdrasil with Tools & Skills

> ⚠️ **After installation, do not edit files in this repository.** All customization (new skills, tool grants, capability registry) happens in the installed location (`~/.config/opencode/skills/yggdrasil/`, `~/.config/opencode/agents/yggdrasil/`, etc.). The repo is only used for framework upgrades. Changes made to the repo after install will be lost on the next upgrade.

The repo is only needed for the initial install and framework upgrades — keep a full (non-shallow) clone of it: upgrades decide which stale files to remove by reading the checkout's git history, and without that history the cleanup degrades to `agents/` and `commands/` only (the installer prints a notice when this happens). Locally modified installed files are overwritten on every upgrade with no backup copies, so keep your config directory under its own version control. Once installed, all extension happens in the installed location, via two paths that end in the same regeneration step: **add a new skill** to a specialist (a Markdown file), or **grant a new tool** to a specialist (a permission + registry entry). Both feed the same generator and surface in the same capability inventory.

### Add a New Skill to a Specialist

Specialist skills (Mimir, Brokk, Heimdall, Kvasir, Bragi) are plain Markdown files discovered from the installed skills tree — no agent definition edits are needed; each specialist's permission allowlist already admits any skill matching its own prefix (e.g., `brokk-*`). Unlike Odin's skills, they are **not** picked up by planning automatically: after adding one, you must regenerate the capability inventory, or Odin and Kvasir will not know it exists.

1. **Create the skill file** in the installed skills tree:

   ```bash
   $CONFIG_BASE/skills/yggdrasil/<agent>/<agent>-<name>/SKILL.md
   ```

    Mandatory skills live in the feature directories `research/`, `memories/`, `deliberation/`, `architecture/`, `engineering/`, and `tdd/`; optional skills install flat at `<agent>/<agent>-<name>/`.

   where `<agent>` is one of `mimir`, `brokk`, `heimdall`, `kvasir`, `bragi`. The frontmatter requires `name` (must exactly match the directory name) and a one-line `description` phrased by role — never naming any agent:

   ```yaml
   ---
   name: <agent>-<name>
   description: <one-line, agent-neutral description>
   ---
   ```

   Every skill Yggdrasil ships — mandatory feature-directory skills and optional per-agent bundles alike — uses the same five sections, in this relative order: `## Purpose`, `## When to Use`, `## Workflow`, `## Quality Criteria`, `## Anti-Patterns`. That is the framework's own internal convention, applied uniformly across the shipped skill set and enforced there by `scripts/validate.sh` (Check 2). It is not a requirement imposed on you: a skill you define for your own use may be structured however suits you — `validate.sh` only ever validates this repo's shipped skills, never one of yours.

   If you do choose to follow the shipped convention — for consistency with the shipped set, or because you intend to contribute the skill back to the framework — then those five sections are a floor, not a ceiling. A skill **may** add further top-level sections when its domain genuinely calls for them — for example a `## Boundaries` section making operating limits explicit, or an `## Output Contract` section defining a structured handoff to the next step — provided all five mandatory sections remain present and keep their required relative order. Add such sections only when they carry real instruction; they are not a place for filler.

2. **Regenerate the capability mirror**:

   ```bash
   $CONFIG_BASE/yggdrasil/generate-capabilities.sh
   ```

   This harvests the new skill's frontmatter into `$CONFIG_BASE/skills/yggdrasil/shared/capability-inventory/SKILL.md`, making it visible to Odin and Kvasir. **This step is required — nothing regenerates it for you** — a skill added without regeneration is invisible to planning. You can check for drift first by appending `--check` to the same generator command: it exits 0 when the installed inventory is fresh and non-zero with a drift report when the installed tree has moved on (or the inventory is missing). (`setup.sh` reruns the generator on every install and upgrade, so fresh installs are always current.)

For example, `$CONFIG_BASE/skills/yggdrasil/brokk/brokk-shell-scripting/SKILL.md` (frontmatter `name: brokk-shell-scripting`) appears in the inventory under **implementer** as `shell-scripting` after regeneration.

### Grant a New Tool to a Specialist

1. **Grant the tool** in the installed agent definition file:

   ```bash
   $CONFIG_BASE/agents/yggdrasil/<agent-name>.md
   ```

   Add the tool to the agent's `permissions` rule array as an explicit allow — e.g. a new MCP tool `<server>_<tool>` or a locally-available executable:

   ```yaml
   permissions:
     # … existing rules unchanged …
     - {action: <server>_<tool>, resource: "*", effect: allow}
   ```

   (Rule order matters — the last matching rule wins; keep the deny-all first rule and add the new allow after it.)

2. **Register the capability** in the installed custom-capabilities file:

   ```bash
   $CONFIG_BASE/yggdrasil/custom-capabilities.yaml
   ```

   ```yaml
   custom_capabilities:
     - name: <capability-slug>
       role: <researcher|implementer|reviewer|strategist|communicator>
       summary: <one-line, role-phrased description>
   ```

3. **Regenerate the capability mirror**:

   ```bash
   $CONFIG_BASE/yggdrasil/generate-capabilities.sh
   ```

   This updates `$CONFIG_BASE/skills/yggdrasil/shared/capability-inventory/SKILL.md`, making the new capability visible to both Odin and Kvasir immediately.

### Built-In Capability Inventory

Both Odin and Kvasir maintain awareness of all available capabilities — built-in skills plus custom-granted tools — by independently loading the same **`capability-inventory` skill** at the start of task execution/planning. No relay, copying, or curation needed — both agents load the same source directly via name-based discovery.

The inventory is assembled from two sources: **built-in skills** (harvested automatically from agent and skill frontmatter) and **custom capabilities** (read from `custom-capabilities.yaml`). The generator is created at install time and can be re-run after adding custom tools. Custom tool grants are managed post-install in `$CONFIG_BASE/yggdrasil/custom-capabilities.yaml` and `$CONFIG_BASE/agents/yggdrasil/`, never in the repo.

**When to regenerate the capability inventory:**

After you add a new skill or grant a new tool to a specialist, you must regenerate the inventory so Odin and Kvasir know about it:

```bash
$CONFIG_BASE/yggdrasil/generate-capabilities.sh
```

This is a one-line command that harvests all skill frontmatter and custom capabilities into a single `capability-inventory/SKILL.md` file. Without regeneration, your new skill or tool will be invisible to planning and task execution. To check for staleness without regenerating anything, run the same generator with `--check` — it exits 0 when the installed inventory matches the current tree, and non-zero with a drift report (or a missing-inventory report) otherwise. Detection is its whole job: nothing regenerates automatically and no session hooks exist — regeneration stays your explicit act. (`setup.sh` automatically regenerates the inventory on every install and upgrade, so fresh installs are always current.)

### Deliberation Council

Odin provides an optional **Deliberation Council** workflow for high-stakes questions requiring diverse perspectives. It generates multiple viewpoints on a question, synthesizes them into a reasoned conclusion, and delivers the result as a final answer. Use this when you need to explore competing viewpoints, values, or approaches before deciding.

**How it works:**

1. **Optional research phase** — if the question requires factual grounding, Odin conducts targeted research to provide context for the deliberation.
2. **Parallel perspective analysis** — multiple specialists analyze the question from different angles (first-principles, systems-thinking, adversarial, pragmatic, humanistic) in parallel, each arguing their case fully.
3. **Synthesis** — the perspectives are synthesized into a reasoned conclusion that weighs competing arguments.
4. **Final answer** — the synthesis is drafted as a user-facing answer, disclosing its grounding and preserving minority views.
5. **Review** — the final answer is independently reviewed before delivery.

**When to use:** Explicitly request multiple perspectives, use the `/yggdrasil/deliberate` command, or ask for opinions/angles on a question. Factual or executable requests skip this workflow.

**What to expect:** This is a multi-specialist workflow that takes longer than a simple answer. You'll receive a reasoned conclusion that acknowledges competing viewpoints and explains its grounding.

### Research

Odin also provides a **Research workflow** for deep investigation of complex topics. It decomposes the question into single-question research streams, investigates them in parallel with citations and scoped reviews, and consolidates the reviewed findings into a concise, question-targeted, visualization-forward report. State audience/depth wishes in your request ("for developers, deep technical detail"; "executive summary for business people") and the whole run — investigation depth and report rendering — calibrates to them; without them, a documented default applies (technical practitioner, medium depth, concise, answer-first).

**How it works:**

1. **Decomposition** — the question is broken into a bounded set of single-question research streams, each with an expected answer shape and depth budget derived from your audience/depth specification.
2. **Plan checkpoint** — you see the questions and the applied audience/depth interpretation, and can redirect before investigation begins (this is your steering point).
3. **Parallel investigation** — each stream answers its one question independently, with findings grounded in live sources and backed by specific citations.
4. **Scoped review** — each stream is reviewed on its scoped outcome: was this specific question answered correctly, with proof.
5. **Final answer** — the reviewed findings are consolidated into a concise, answer-first report — tables, comparison matrices, and Mermaid diagrams wherever they communicate better than prose — that names its own boundaries (what was covered, what was not, what remains uncertain), and the report is independently reviewed before delivery.

**When to use:** Explicitly request research, investigation, or deep analysis, or use the `/yggdrasil/research` command. Factual or executable requests skip this workflow.

**What to expect:** This is a multi-specialist workflow that takes longer than a simple answer. The plan checkpoint gives you a chance to steer the investigation. You'll receive a concise, answer-first report — visualizations where they beat prose, citations throughout — with clear boundaries on what was and wasn't covered.

### Architecture

Odin also provides an **Architecture workflow** that produces a single [arc42](https://arc42.org)-structured architecture document — and persists it into your project. There is one workflow and no mode to choose or state: the objective decides what the document holds, whether that is recording the architecture a codebase already has ("document the architecture of this repo") or deciding it for a bounded objective ("decide the architecture for the new billing module"). Each structurally significant decision is written as a separate Architecture Decision Record evaluating at least two options against the quality goals, and when a change implementation will follow, the document also carries a breakdown into work packages.

What varies is not a mode but the state of the target: if no architecture document exists at the location, the workflow writes the in-scope sections from scratch; if one does, it writes only the sections the objective changes and merges them in document-by-document.

**How it works:**

1. **Architecture context (conditional)** — structural facts are gathered and independently reviewed when the structure is not already established: module boundaries, entry points, boundary interfaces, the concepts the code already embodies, and any existing architecture documentation. Skipped when the conversation already established that structure, or when the objective is greenfield — and the skip is recorded with its reason, never taken silently.
2. **Drafting** — the architecture is written into a single working document: sections pruned to what the objective actually affects with a reason on each omission, every claim about existing code citing a path, decision records at `Status: Proposed`, and a layout map assigning every heading to the file that will hold it. This is deliberately the one step with no review of its own — the checkpoint below and the persistence review are its gates.
3. **Ratification checkpoint** — you see the decisions awaiting your ratification, the context review verdict (or the reason context was skipped), and where the result will be persisted (this is your steering point). You may withhold individual decisions — those records persist at `Status: Proposed` — or decline persistence altogether.
4. **Persistence** — the ratified content is written into your project following the layout map: the folder layout is created when none exists, and merged into document-by-document when one does — never overwritten and never deleted from, so a document a later revision replaces is kept and listed as superseded. This step is independently reviewed.
5. **Final answer** — the outcome is drafted as a user-facing summary and passes the final review gate before delivery.

**When to use:** Use the `/yggdrasil/architect` command, or explicitly ask to document, describe, or decide architecture, or to write an arc42 document or a decision record. Asking how an undocumented codebase is structured may be offered as a suggestion.

**Architecture or engineering?** If your request carries implementation intent — "decide the architecture, *then build it*" — use `/yggdrasil/engineer` instead. The Software Engineering workflow owns architecture-before-implementation and runs this workflow to completion as one of its stages, so you get the same document plus the code. Use `/yggdrasil/architect` when the document *is* the deliverable.

**What to expect:** A multi-specialist workflow — three dispatches for a run whose context is already established, five when architecture context has to be gathered first, one when you decline persistence, plus two more when it runs on its own rather than as a stage of the Software Engineering workflow (the final answer and its review gate) — so noticeably slower than asking for a description of the structure. Persistence is the default: at the checkpoint you may decline it and keep the result as a transient working document instead.

**What you get:** a `docs/architecture/` directory (or a location you name) laid out one folder per arc42 section — `01-introduction-and-goals/` through `12-glossary/`. Each folder holds a generated `README.md` index and one or more topic documents, so a section split into parts stays navigable: section 5 may hold one document per building block, section 8 one per cross-cutting concept. Decision records live in `09-architecture-decisions/` beside that section's index, which doubles as the decision log. The top-level `README.md` is the document's index and the place to start reading. Every index is generated — edit the topic documents and the records, not the indices.

**If a run is stopped:** a run that halts at a failed review leaves whatever persistence had already written in your project. That is deliberate — the workflow does not delete files it created, and it names the path in its answer. Delete it yourself if you do not want it, or leave it for the next run to merge into.

### TDD

Odin also provides a **TDD workflow** that implements a bounded change test-first and lands it in your project as reviewed commits. There is one form and no mode to choose: the objective is implemented red → green → refactor, and code reaches history only after every review gating it has passed. The same workflow runs standalone and as the Software Engineering workflow's implementation stage, with identical mechanics.

**How it works:**

1. **Behavioral context (conditional)** — what each touched path does today, the engineering conventions beside it, the exact test commands, and a genuinely executed baseline run are gathered and independently reviewed. Skipped only when the conversation already established all of that, or when the objective is greenfield — and the skip is recorded with its reason, never taken silently.
2. **Plan** — one working document fixes the work package, the execution shape, and the commit plan: which packages land together, in what order, under which message, on which branch. This is deliberately the one step with no review of its own — the checkpoint below and the execution reviews are its gates.
3. **Plan checkpoint** — you see the packages with their acceptance criteria, the baseline result, the commit plan, the branch, and the risks (this is your steering point). You may adjust the packages, the batches, the messages, or the branch.
4. **Packages** — each package is implemented red → green → refactor: failing tests traced to acceptance criteria first, then the minimal implementation, then a behavior-preserving refactor. Every package returns run evidence and is independently reviewed **while still uncommitted**.
5. **Integration (only after a parallel wave)** — packages run in parallel only when their write sets are disjoint and their contracts are fixed up front; a wave is followed by a session that runs the full suite and closes the seams.
6. **Commits** — a fresh commit session records each planned batch: it re-runs the full suite on the combined tree and commits only after every review gating that batch has passed — and each commit is itself reviewed.
7. **Final answer** — the outcome is drafted as a user-facing summary and passes the final review gate before delivery.

**When to use:** Use the `/yggdrasil/tdd` command, or explicitly ask for test-driven development or a test-first implementation of a bounded change. A bug with a reproduction or a small feature with stated behavior may be offered as a suggestion.

**TDD or engineering?** If your request needs requirements pinned down, a design decided, or is expected to split into several work packages, use `/yggdrasil/engineer` instead. The Software Engineering workflow owns analysis-and-architecture-before-implementation and runs this workflow to completion as its implementation stage, so you get the same reviewed commits plus the requirements and the architecture. Use `/yggdrasil/tdd` when the change fits the existing structure and its behavior is already clear.

**What to expect:** A multi-specialist workflow — a plan checkpoint plus several reviewed dispatches per package and per commit — so noticeably slower than implementing directly. If planning finds the change needs more than one package and no architecture document exists, the run ends there and points you at `/yggdrasil/engineer`, with nothing left in the tree.

**What you get:** tested code landing as reviewed, green commits on a `feature/`, `fix/`, or `refactor/` branch — never on `main`. Work left uncommitted because a review blocked the run stays in your working tree and is disclosed, never reverted.

### Software Engineering

Odin further provides a **Software Engineering workflow** for building a bounded objective as working, tested code. It decides an explicit shape up front — whether to analyze requirements, whether to decide architecture — then runs the [TDD workflow](#tdd) as a stage to implement test-first across one or more independently reviewed work packages. Use this when you want requirements pinned down and the design decided and reviewed before code is written, rather than implementing straight away. Every skill it uses — its own and the Architecture workflow's, which it runs as its architecture stage — is mandatory and installs unconditionally, so it depends on zero optional skills and behaves identically whichever optional skill sets you accepted or declined at install time.

**How it works:**

1. **Shape decision** — Odin records which steps will run and why, before dispatching anything.
2. **Business analysis (optional)** — the objective is analyzed into stakeholders, scope, testable acceptance criteria with stable IDs, ranked quality goals, non-functional targets, assumptions, and open questions — with no solution prescribed.
3. **Architecture (optional)** — the [Architecture workflow](#architecture) is run to completion as a stage, producing an arc42 document pruned to the sections the objective actually affects, with each significant decision written as a separate Architecture Decision Record (at least two options evaluated against the quality goals), plus a breakdown into work packages. Ratification and persistence happen inside that stage, at its own checkpoint; nothing here re-ratifies or persists. No implementation plan is formed before the stage completes.
4. **TDD stage** — the [TDD workflow](#tdd) is run to completion as a stage: its context gate, plan, plan checkpoint, reviewed packages, integration, and review-gated commits, exactly as when invoked standalone.
5. **Final answer** — the outcome is drafted as a user-facing summary (shape taken, acceptance-criteria coverage, test evidence, commits landed, assumptions, open risks, document locations) and independently reviewed before delivery.

**When to use:** Use the `/yggdrasil/engineer` command, or explicitly ask for the engineering workflow, or for requirements and architecture work ahead of implementation. Plain test-driven-development requests for a bounded change route to the [TDD workflow](#tdd) instead. A non-trivial implementation request (new component, multi-module feature, new integration) may be offered as a suggestion. Plain implementation requests — a bug with a repro, a small stated change — skip this workflow and take the ordinary implement → review path.

**What to expect:** This is the heaviest packaged workflow — substantially slower and more dispatch-intensive than implementing directly. The TDD stage's plan checkpoint gives you a chance to adjust the shape, the packages, and the commit plan before code is written. You'll receive tested code, and — when the architecture step ran — the architecture persisted as a `docs/architecture/` directory in the project: one folder per arc42 section, each with its index and topic documents, and the accepted decision records under `09-architecture-decisions/`. Code lands as reviewed, green commits on a `feature/`, `fix/`, or `refactor/` branch — never on `main`.

## Development

### Validation

```bash
scripts/validate.sh    # or: bash scripts/validate.sh
```

The validator is read-only and reports PASS/FAIL per check. It verifies that agent frontmatter parses, that skill frontmatter and required sections are present, that the shared orchestration content in the Odin agent files stays byte-identical to regenerated output, and that subagent prompts and skills never reference other agents by name (subagent isolation).

To test a change to an agent or skill: edit the source file, run `scripts/validate.sh`, and (for Odin files) regenerate via `scripts/generate-odin-agents.sh` before committing.

### Generated Files — Critical Rule

**All files under `agents/` are generated output.** Never edit them directly. Instead:

1. **For Odin agents** (odin-autonomous.md, odin-guided.md, odin-interactive.md):
   - Edit the source templates in `scripts/odin-generator/`:
      - `preamble.template.md` — frontmatter and title (contains `{{MODE_TITLE}}` and `{{DESCRIPTION}}` substitution tokens)
      - `shared-body.template.md` — shared orchestration content (Responsibilities, Boundaries, Conventions, Planning, Execution, Review & Quality Gates)
      - `communication-policy-{mode}.fragment.md` — mode-specific Communication Policy (one file per mode: autonomous, guided, interactive)
   - Regenerate: `scripts/generate-odin-agents.sh`
   - Verify parity: `scripts/validate.sh` (Check 4) or `scripts/ci-smoke-odin-generator.sh`

2. **For subagent files** (bragi.md, brokk.md, heimdall.md, kvasir.md, mimir.md):
   - Edit the source templates in `scripts/subagent-generator/`:
      - `{agent}.template.md` — agent-specific definition (frontmatter, Role, Responsibilities, Boundaries, Role Discipline)
      - `workspace.fragment.md` — shared Yggdrasil Workspace section (used by all five subagents, including brokk)
      - `tooling.fragment.md` — shared Workfile tooling section (used by the four Workfile authors: bragi, heimdall, kvasir, mimir)
      - `memory.fragment.md` — shared Yggdrasil Memory section (used by all five subagents)
      - `{agent}.workflow.template.md` — per-agent Workflow section, appended as the document's tail
   - Regenerate: `scripts/generate-subagents.sh`
   - Verify parity: `scripts/validate.sh` (Check 4) or `scripts/ci-smoke-subagent-generator.sh`

**Why?** The generators ensure consistency across variants and prevent accidental divergence. Editing generated files directly causes them to fall out of sync with their templates — a future regeneration (by CI, a contributor, or a task) will silently overwrite your changes. The validation gate (`scripts/validate.sh` Check 4) catches this at commit time.

---

*Yggdrasil — Ever green, ever growing. The tree that connects all things.*
