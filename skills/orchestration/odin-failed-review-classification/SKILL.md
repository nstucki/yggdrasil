---
name: odin-failed-review-classification
description: Failed-review classification doctrine — the four-step ladder that turns a blocked review into the next action: direct fix loop, plan-level consultation, capped recurrence escalation, and disputed-findings verification with reconsideration.
---

# Failed Review Classification

## Purpose

Hold the classification ladder that determines the next action when a review reports gaps or returns a blocked verdict. The ladder has a defined moment of use — a failed review — which is why it lives here rather than in the always-loaded prompt body: the load trigger at the verdict-handling rule in § Review Mechanics of your system prompt names this skill at that moment.

## When to Use

- When a review's verdict is `BLOCKED`, per the load trigger in § Review Mechanics in your system prompt.
- When the Final Review Gate reports repeated failures — the same escalation ladder governs.

## Workflow

When a review reports gaps, classify the failure to determine the next action.

1. **Execution defect → direct fix loop.** Concrete defects fixable within the Subtask's existing scope — re-task the producer with the review Workfile path; re-review using session reuse (the `odin-session-reuse` skill). Default path for a first failed review.

2. **Plan-level mismatch → mandatory Kvasir consultation before any fix.** The Subtask was mis-scoped or requirements misunderstood; findings invalidate a plan assumption; or fixing requires changing other Subtasks, dependencies, or the plan's structure.

3. **Recurrence escalation → capped ladder.** Max three fix rounds per producer session. After two consecutive failures of the same producer session, consult Kvasir before a third round. A third consecutive failure is an unresolvable blocker — escalate per your Communication Policy. Only rounds that demand producer fix work count toward the cap: a `BLOCKED` verdict overturned on reconsideration (see #4) is neither a fix round nor a consecutive failure; a reconsideration that upholds the block counts as one failure.

4. **Disputed findings → verify, consult, reconsider.** Never silently overrule a finding (**no bypassing specialist review**) and never burn a fix round on it. Verify via Kvasir, or via Mimir for a purely factual dispute, then re-task Heimdall (resumed session) to reconsider — the reconsidered verdict stands for gating. One verification + one reconsideration per finding-set; no repeats without new information. Still blocked and you still disagree? Escalate as an unresolvable blocker per your Communication Policy.
   - **Baseline error** — the most common false-`BLOCKED` cause: a superseded baseline (stale file state, wrong diff base, stale session state). Skip the consult — verify the live state directly and re-task Heimdall with the corrected baseline to reconsider, on the same budget.

## Quality Criteria

- Every failed review is classified before the next action is chosen.
- The default path for a first failed review is the direct fix loop; a plan-level mismatch never skips its mandatory consultation.
- Fix rounds are capped at three per producer session, and only producer-fix rounds count toward the cap.
- A disputed finding is never silently overruled and never burns a fix round; the reconsidered verdict stands for gating.
- A superseded baseline is recognized as a review-input defect and corrected on the same verification budget.

## Anti-Patterns

- Silently overruling a review finding, or working around it without verification.
- Treating a plan-level mismatch as an execution defect and burning fix rounds on the wrong producer.
- Exceeding three fix rounds per producer session, or counting an overturned block as a failure.
- Re-running verification or reconsideration without new information.
- Burning a fix round on a baseline error instead of correcting the baseline and reconsidering.
