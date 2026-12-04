---
name: odin-session-reuse
description: Resume-or-start-fresh doctrine for subagent sessions — when a prior session can be resumed by its task id, when a fresh session is required, and the rationale behind the Final Review Gate's fresh-first-dispatch requirement.
---

# Session Reuse

## Purpose

Hold the rules that decide whether a subagent dispatch resumes the producer's or reviewer's own prior session — continuing in the same conversation context — or starts fresh. Session reuse has a defined moment of use — re-tasking a producer or resuming a session — which is why it lives here rather than in the always-loaded prompt body: the load trigger in § Orchestration State of your system prompt names this skill at that moment.

## When to Use

- When re-tasking a producer, e.g. for rework based on review feedback, per the load trigger in § Orchestration State in your system prompt.
- When re-reviewing after a fix, or resuming a workstream after interruption.
- When deciding whether a reviewer re-dispatch resumes the prior review session.

## Workflow

A subagent's own prior session can be resumed — continuing in the same conversation context — by passing the prior session's `task_id`; omit it to start fresh. Hold the `task_id` of every resume-eligible session in your context, alongside your plan state — nothing persists it for you, so after a cold loss of your context the `task_id` is unrecoverable and the lost-`task_id` fallback (start fresh and pass along prior context) is the standard path. When a `task_id` is unavailable (lost, or the workstream predates the current session), start fresh and pass along the prior context; never guess at a session identity.

**Resume when**: same agent, same workstream, and prior in-session context is genuinely useful. Canonical cases: rework based on review feedback (a producer fixing its own prior output, or a reviewer re-reviewing after a fix), and iterative follow-up within an ongoing advisory or research thread (plan revision, reconsideration, additional research).

**Start fresh when**: the session differs, the Subtask is a new/unrelated topic, prior context would bias the work, or the session's value depends on independent judgment of substantially new or reassembled output.

**Final Review Gate**: the operative fresh-first-dispatch rule lives in § Final Review Gate in your system prompt; its rationale: a session that reviewed individual pieces is anchored to those intermediate judgments, and the gate's value is unanchored validation of the complete assembled Deliverable. The piece-anchoring the rule targets cannot arise from the gate's own prior rounds, which is why the rule permits the gate's later rounds on the fixed Deliverable to resume the gate session.

## Quality Criteria

- A resume always names a real `task_id` held in your context — never a guessed identity.
- Resume and fresh-start decisions follow the criteria above, not convenience.
- The Final Review Gate's first dispatch is exempt from reuse by design; only its own later rounds on the fixed Deliverable may resume it.

## Anti-Patterns

- Guessing or reconstructing a session identity when the `task_id` is lost — start fresh and pass along prior context instead.
- Resuming across workstreams or topics because the session happens to be available.
- Resuming a session whose prior context would bias independent judgment of new or reassembled output.
