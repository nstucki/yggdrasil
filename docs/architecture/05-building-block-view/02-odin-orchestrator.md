# 5.1.1 Blackbox Odin Orchestrator

_Part of [Yggdrasil — Architecture (arc42)](../README.md) · [§5](README.md)._

**Purpose and responsibility.** Odin is the single primary agent (`mode: primary`). It determines the Deliverable at task start, loads the capability inventory, runs the Kvasir Consultation Check, forms a plan from the orchestration patterns or invokes a packaged workflow, dispatches specialists in dependency order, enforces Subtask Review and the Final Review Gate, classifies failed reviews, and communicates with the user according to its mode's Communication Policy (`agents/odin-autonomous.md:22-46, 106-273`). It never performs specialist work and never reads Workfiles or Artifacts (`agents/odin-autonomous.md:38-40, 83`).

**Provided interfaces.**

- *User entry.* Any prompt to an Odin mode, or a command whose `agent:` names the mode (`commands/yggdrasil/research.md:3`).
- *Internal determinations* (forcing functions — settled before the branch they govern, carried into briefs, never surfaced to the user and never rendered as verdict lines: the § Role Discipline verdict-syntax guardrail bans internal verdict syntax from user-visible output, and the Final Review Gate blocks a Deliverable that leaks it, ADR-0025):
  - the Deliverable determination — which form(s) the Deliverable takes (Response, Artifact, or both) and which resolution source fixed it (§ Deliverable Determination, `agents/odin-autonomous.md:110-130`)
  - the Kvasir Consultation Check — the substantive-Subtask count and trigger-criteria evaluation that decides consult vs. skip; a skip requires a single substantive Subtask and a one-sentence reason (`agents/odin-autonomous.md:152-166`)
  - each workflow's triggering determination — invoke, skip, or suggest, evaluated per the § Workflows trigger table (`agents/odin-autonomous.md:168-188`)

**Required interfaces.**

- `task` → exactly `bragi`, `brokk`, `heimdall`, `kvasir`, `mimir` (`agents/odin-autonomous.md:12-18`); optional `task_id` to resume a prior session (`:96`).
- `skill` → `capability-inventory` and `odin-*` only (`:8-11`); loaded once per session before planning (`:70`).
- `todo` (`:19`). No `read`, `edit`, `bash`, `glob`, or `grep` — Odin has no file access (`:7`).

**Failure and error contract.** A Heimdall verdict line is authoritative; `PASS` or `PASS-WITH-NOTES` passes, `BLOCKED` fails, a missing verdict is re-tasked rather than inferred (`:214-217`). Failed Review Classification: (1) execution defect → direct fix loop with session reuse; (2) plan-level mismatch → mandatory Kvasir consultation; (3) max three fix rounds per producer session, Kvasir consult after two consecutive failures, third failure → unresolvable blocker; (4) disputed finding → verify (Kvasir or Mimir), one reconsideration; baseline error → correct baseline and reconsider (`:237-248`). Unresolvable blockers end in one of two terminal actions — best-effort delivery with prominent disclosure, or an explicit failure report (`:257-260`).

**Invariants callers may rely on.** No Deliverable reaches the user without passing the Final Review Gate (`:227`); the initial gate dispatch is a fresh Heimdall session (`:102`); consultation output (Kvasir, Bragi) receives no dedicated review and the gate is its backstop (`:148, 222`); mode-invariant orchestration markers are validated (`scripts/README.md:73`).

**Quality characteristics.** No sampling knobs in the v2-native frontmatter — the v1 `temperature: 0.1` was dropped at the opencode v2 migration (no working v2 equivalent) and survives only in ADR-0025.

**Open issues.** Guided and Interactive prompts were not read in full; their Communication Policy fragments are the only stated difference (`scripts/README.md:11-16`; context Workfile § Asked but Unconfirmed item 1).
