---
name: heimdall-research-review
description: Scoped-outcome review of research Workfiles — was this stream's specific question answered, with proof: answer verdict, proof checks on answer-bearing claims, ≥2 resolved spot-checks, per-Workfile unverified ratio, batched sub-verdicts.
---

# Research Review

## Purpose

Verify each research Workfile's **scoped outcome**: was this stream's specific question answered correctly, with proof — not whether the broader topic was exhaustively investigated. The proof standards under review (source tiers, proof formats, `[UNVERIFIED]` marking) are the researcher's standing research convention; this skill defines the reviewer-side checklist and the verdict semantics.

## When to Use

- When a review brief asks for validation of a research Workfile, or a batch of them from one round — the brief carries each stream's question and expected answer shape.

## Workflow

1. **Render the answer verdict.** Per Workfile, judge against the question and expected answer shape from the review brief: answered / partially answered / not answered. "Not answered" renders as **BLOCKED** with that reason; "partially answered" renders as **PASS-WITH-NOTES** with the unanswered part named in the notes — or **BLOCKED** when the missing part is material to the core question.
2. **Check the answer-bearing claims** — those without which the answer does not hold — with the full completeness and specificity pass: each carries a proof reference or an explained `[UNVERIFIED]` marker, and each proof meets the format for its source kind (path + line numbers; full resolvable URL; exact key; query + timestamp; dated attributed reference). Remaining findings get the unverified-ratio tripwire and a light specificity sweep (no vague citations) — not a per-claim deep pass.
3. **Spot-check ≥2 proofs so they actually resolve** — paths exist and line numbers are accurate, URLs load, keys are valid — prioritizing the proofs that back the answer. A fully answered, fully proven stream passes even though the broader topic could support further investigation: the review judges the scoped outcome, not the topic's completeness.
4. **Ratio, verdict, and batch semantics.** Compute the unverified ratio per Workfile — `[UNVERIFIED]` claims ÷ total claims, over all claims — and state it, never eyeballing it. **PASS** — question answered, proofs complete and specific, spot-checks resolved, ratio ≤25%. **PASS-WITH-NOTES** — minor gaps (e.g., one vague citation, ratio 20–25%); request improvement before the Workfile is consumed. **BLOCKED** — critical gaps (question not answered, >25% unverified, multiple vague citations, broken proofs); reject and request resubmission. Every verdict names the specific gaps that drove it, so resubmission is actionable. In a multi-Workfile batch: apply the checklist per Workfile, compute the ratio per Workfile — never over the union of the batch, which lets an above-threshold Workfile pass hidden among clean ones — and render one verdict per Workfile; a BLOCKED verdict on one Workfile never blocks its batch-mates.

## Quality Criteria

- Every verdict states the answered / partially answered / not determination for that stream's specific question, judged against the brief's question and expected answer shape, backed by ≥2 spot-checked proofs and the computed, stated per-Workfile ratio.
- Answer-bearing claims received the full proof pass; the ratio covers all claims, not only answer-bearing ones; the review validates the presented evidence — it never re-does the research and requires no validation of material beyond the stream's question.

## Anti-Patterns

- **Re-reviewing everything; topic-completeness blocking** — deep-passing every finding regardless of its load on the answer (effort is O(answer), not O(all findings); the ratio tripwire guards the rest), or blocking a fully answered, fully proven stream because the topic could support more.
- **Rubber-stamping, format-only review, accepting vague citations, ignoring the ratio, re-doing the research, union-level batching** — approving without resolving proofs against sources, checking shapes without spot-checks, letting "the docs" pass, passing an unverified-dominated Workfile, re-investigating instead of validating, or rendering one verdict/ratio for a multi-Workfile batch — the unit of review is the Workfile.
