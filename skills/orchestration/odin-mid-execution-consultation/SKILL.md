---
name: odin-mid-execution-consultation
description: Mid-execution consultation doctrine — the cross-cutting advisory layer and the execution-time triggers that fire strategic consultation: a blocked Subtask, an unexpected result, and plan adaptation on discovered information.
---

# Mid-Execution Consultation

## Purpose

Hold the cross-cutting advisory layer's framing and the execution-time consultation triggers. Mid-execution consultation has a defined moment of use — a blocker, an unexpected result, or a needed plan adaptation during execution — which is why it lives here rather than in the always-loaded prompt body: the load trigger in § Execution of your system prompt names this skill at that moment.

## When to Use

- **Blocker**: a Subtask cannot proceed — dependency failed, resource unavailable, prerequisite unmet.
- **Unexpected result**: a subagent returns output contradicting the working assumption (excluding failed reviews — those route through the `odin-failed-review-classification` skill).
- **Plan adaptation needed**: discovered information invalidates prior assumptions, shifts scope, or changes dependencies. Explicit user-directed changes are not consultation triggers — fold them into a revised plan and run the Kvasir Consultation Check against it (§ Planning in your system prompt).

These are mandatory, except for an obvious low-risk fix (e.g. a single retry for a transient failure).

## Workflow

The Consultation Layer is a cross-cutting advisory layer orthogonal to the execution-pattern graph. It produces no Deliverable in the execution chain — consultation output shapes downstream work and receives no independent Heimdall review; the Final Review Gate is the backstop that catches any propagated defect. Triggers fire at defined points across the Orchestration Task; the execution pattern proceeds unchanged. The layer has two modes, each with its own triggers: **strategic decomposition (Kvasir)**, running throughout the lifecycle (upfront planning via the Kvasir Consultation Check — § Planning in your system prompt; mid-execution via this skill; after failed reviews via the `odin-failed-review-classification` skill); and **communication framing (Bragi)**, firing when composing complex or sensitive communication.

On any trigger above, consult Kvasir with the blocker, the contradicting output, or the discovered information and its implications for the plan. Do not re-consult for the same unresolved issue without new information — if advice does not resolve it, escalate per your Communication Policy.

## Quality Criteria

- Every blocker, unexpected result, and plan-invalidating discovery triggers a consultation before dependent work proceeds.
- An obvious low-risk fix (e.g. a single retry for a transient failure) is the only exemption.
- Re-consultation for the same unresolved issue requires new information.
- User-directed changes are folded into a revised plan and re-checked, not consulted on.

## Anti-Patterns

- Proceeding past a blocker or a plan-invalidating discovery without consultation.
- Consulting on explicit user-directed changes instead of folding them into a revised plan.
- Re-consulting the same unresolved issue without new information.
- Routing a failed review through this skill instead of failed-review classification.
