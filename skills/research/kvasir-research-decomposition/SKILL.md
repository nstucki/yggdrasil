---
name: kvasir-research-decomposition
description: Decompose a research question into a Question Sheet of parallel single-question streams — each with an answer requirement and depth budget derived once from the detail profile — with dependency and evidence-scope marking and volumetric batching for large homogeneous sets.
---

# Research Decomposition

## Purpose

Decompose a research question into a **Question Sheet**: a bounded set of research streams, each carrying exactly one specific, independently answerable question, planned for parallel execution with dependencies and evidence scopes marked. This skill is the **single interpretation point** for the Detail Profile: it derives each question's answer requirement from the profile, so no downstream session re-interprets it.

## When to Use

- On the Research workflow's decomposition step — and again on reconsideration rounds, where you adjust the existing Question Sheet (refine, drop, or add streams as the reviewed findings warrant, preserving the original research question and scope), never re-decomposing from scratch.
- When a research task must be partitioned into parallel-executable units, including large homogeneous sets of similar units needing volumetric batching.

## Workflow

1. **Interpret the Detail Profile once.** Receive the profile (free-form audience/depth text) verbatim from the brief and quote it verbatim in the plan header. Derive, per question, the operational **answer requirement**: the expected answer shape (e.g., "short verdict + evidence table", "narrative with citations") and a **depth budget** bounding both investigation depth and answer length. Never coerce the profile into a tier set; every requirement cites the profile as its basis.
2. **Formulate the questions.** Restate the core research question in one line, then derive a bounded set of specific questions — each one sentence, each independently answerable, each with a stated why-it-matters link to the core question. Bound Q: default 3–6; 1 is valid for a narrow question; above ~8 requires a stated one-sentence justification. Question count calibrates to the profile's depth, not to a fixed number.
3. **Emit the Question Sheet.** One entry per question: (a) the question; (b) why it matters; (c) the expected answer shape, from the profile; (d) the depth budget; (e) an evidence-scope hint wherever overlap is likely — which sources or areas this stream reads, so two streams do not re-gather the same evidence; (f) named dependencies on other questions. Independent questions run in one parallel wave; dependent chains sequence, earlier answers informing later briefs.
4. **Scale to target volume (volumetric batching).** Two axes: topical (by subject) and volumetric (by count of independent units). When the scope enumerates many similar, independent units (repositories, services, packages, endpoints, files), batch the units — do not collapse them into one stream because they share a topic; topical unity is not a dependency, and a batch counts as one stream: one shared question, uniform per-unit output schema. Record an explicit one-line scaling verdict: `Scaling check: independent units=<N or estimate>, homogeneous=<yes/no>, per-unit depth=<deep/shallow> → <single stream — reason | K batches of ~M units, grouped by <seam>>`. Default to parallel batches whenever N exceeds what one research pass can cover at the required per-unit rigor (guideline: N > ~20 for per-unit analysis; higher for shallow scans); a single-stream plan for such a set requires a stated one-sentence justification — batching is the default posture, single-stream the exception. Size batches from per-unit depth — deep per-unit analysis → ~10–30 units per batch; shallow scans (metadata, presence checks) → ~100–200 per batch; derive K = ceil(N / batch size) — and group by natural seams (owner, directory, language, domain, size) or deterministic slices (round-robin, lexicographic) so batch membership is unambiguous and reproducible. Respect the requesting agent's practical dispatch limits: when K is large, plan waves of parallel batches rather than inflating batch size. Whenever K > 1, plan one integration stream alongside the batches — its question is how the per-unit findings combine into the core answer — so consolidation has a single planned integration point. Calibration: "analyze 770 repositories for CI configuration patterns" → `Scaling check: independent units=770, homogeneous=yes, per-unit depth=deep → 8 batches of ~96 repos, lexicographic slices`, executed in waves, plus one integration stream. Counter-example: "compare build times across 12 repositories" → `Scaling check: independent units=12, homogeneous=yes, per-unit depth=deep → single stream — one pass covers 12 units at full rigor`.
5. **State expected rounds.** One line. If more than one round is plausible, name the specific finding or dependency that would trigger it (e.g., "round 2 likely if the auth question reveals a custom protocol"); if no concrete trigger comes to mind, "expected rounds: 1" is the whole line — never generic sufficiency criteria.

## Quality Criteria

- Every stream carries exactly one specific, independently answerable question, stated so a reader of the surfaced plan can judge whether the stream set covers the core question.
- The Detail Profile appears verbatim in the plan; every answer requirement derives from it; nothing is left for downstream re-interpretation.
- Independent questions run in one wave, dependent chains are named and sequenced, evidence-scope hints guard against duplicated evidence gathering; large homogeneous sets are batched per the recorded scaling verdict; the expected-rounds line carries a concrete trigger or reads "expected rounds: 1".

## Anti-Patterns

- **Wrong stream shape** — topical multi-question streams (the stream unit is one question; topical unity is not a dependency), over-fragmentation beyond what the question and profile warrant, or volume collapse of a large independent set into one stream.
- **Re-interpreting the profile** — deriving answer requirements the profile's verbatim text does not support.
- **Missing dependencies, generic sufficiency criteria** — unmapped feeds between questions; "more research would be nice" instead of a concrete round-2 trigger.
