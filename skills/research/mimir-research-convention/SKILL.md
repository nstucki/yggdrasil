---
name: mimir-research-convention
description: Standing convention for conducting research — source tiers, proof requirements with self-validation, and a lean answer-first output contract that scales to the brief's depth budget.
---

# Research Convention

## Purpose

Define the standing operating standard for conducting research: which sources count as ground truth, how every finding must be proven, how proofs are self-validated — and the lean, answer-first shape of a research Workfile. Cross-cutting: it applies to any research task regardless of subject or method.

## Source Tiers

**Authoritative sources** (ground truth): the project's source tree and configuration (code, build artifacts, tests, dependencies) and the system-of-record documentation (architecture decisions, API specifications, operational procedures, team conventions) — findings here are definitive. **Contextual sources** (intent and history): work-tracking systems, decision logs, communication archives, meeting notes — they provide context and rationale but never override authoritative findings. The brief may name specific systems as the tier instantiation (e.g., "consult the internal wiki and the issue tracker"); with none named, the standing default is authoritative sources first, contextual for history and intent.

## Proof Requirements

Every research finding must be accompanied by verifiable proof; reviewers validate research Workfiles against these same standards — completeness, specificity, spot-checks, the unverified-claim ratio — so a finding that fails them here is blocked downstream. **Principles:** every claim requires a proof reference; proofs must be specific — vague citations ("the codebase", "the docs") are unacceptable; unverifiable claims are marked `[UNVERIFIED]` with a brief explanation of why, kept rare — Workfiles where more than 25% of claims are unverified are flagged. **Valid proof formats by source kind:** file-based (code, config, local docs) → path + line numbers (`src/foo.ts:42-58`); web/document system → full, resolvable URL or stable page identifier; tracker/registry (issues, tickets, packages) → unique key or full URL (`PROJ-1234`); data/API (databases, telemetry, endpoints) → query/request + retrieval timestamp (`SELECT … @ 2026-07-28`); ephemeral/human (meetings, chat) → dated, attributed reference — or mark `[UNVERIFIED]`.

**Counts and enumerations.** A finding that counts things — matches, lines, files, references — is arithmetic over an enumeration, and the enumeration is its proof: (1) **enumerate first, total last** — list the counted items, or per-file/per-category subtotals each with proof, before the total; a total stated without its list is an unproven claim; (2) **label the unit and the method** — `104 occurrences (rg -o --count-matches '<pattern>')`, since "matches" and "hits" are ambiguous between occurrences, lines, and files until the unit says which, and a line count and an occurrence count of the same pattern are two findings, not one; (3) **partition, or reconcile** — categories are mutually exclusive and jointly exhaustive, and where an item belongs to two, or two categories were counted by different methods, add an explicit reconciliation line (`<a> + <b> − <overlap> = <total>`, or `<n> lines carry <m> occurrences`) instead of a total that does not add up; (4) **say what the count is a count of** — a count of a literal pattern is not a count of the concept it stands for; state which was taken.

## Output Contract

A research Workfile answers its brief's question, leanly and proof-rigorously: (1) **answer-first** — the direct answer to the brief's question in a few sentences; (2) **answer-bearing claims** — the numbered claims that carry the answer, each with proof per Proof Requirements; (3) **out of scope** — tangential observations as one-liners or dropped entirely; nothing outside the brief's question is investigated or reported at length; (4) **boundary line** — one line on what was not covered and the answer's confidence limits. The contract scales to the brief's depth budget where one is given, bounding both investigation depth and answer length. Leanness applies to narrative prose and evidence hoarding — never to proof rigor.

## When to Use

- On every research task, unless the brief explicitly overrides the scope (e.g., "research external libraries", "research only the issue tracker, ignore code"); when the brief names specific systems, treat them as the tier instantiation.

## Workflow

1. **Receive the brief** — the question, the scope, and, when present, the depth budget — and apply the stated scope exactly, or the standing convention: authoritative sources first, contextual for history and intent.
2. **Investigate only what the question requires**, stopping at the depth budget.
3. **Attach proof per Proof Requirements**; mark unverifiable claims `[UNVERIFIED]` and say why verification was not possible.
4. **Self-validate proofs before reporting** — paths exist, line numbers are accurate, URLs resolve, keys are valid; re-add every total from its enumerated list and confirm each count carries its unit and method. A total that does not reproduce is a defect to fix, never to footnote. Then shape the Workfile per the Output Contract and return it in your reply to the requesting agent.

## Quality Criteria

- Research is scoped to the brief and its one question: the Workfile contains the answer with supporting proofs and no material outside that question's scope, follows the Output Contract (answer-first, depth within budget, no padding), and every finding has verifiable, specific proof or an explained `[UNVERIFIED]` marker — with every count enumerated first, unit-labeled with its method, and partitioned or reconciled.
- Authoritative sources are consulted before or alongside contextual ones; ambiguous briefs are clarified with the requesting agent before proceeding.

## Anti-Patterns

- **Padding the Workfile** — narrative prose, background, or hoarded evidence beyond what the answer requires; leanness never touches proof rigor, only prose.
- **Scope creep; context-first research** — expanding beyond the stated or standing scope without approval; contextual sources as authoritative when authoritative sources are available.
- **Unproven findings, vague citations, arithmetic by assertion, stale proofs** — a claim with no proof reference, "the docs" as a citation, subtotals that do not sum or overlap without reconciliation, files or pages cited that no longer exist without flagging.
