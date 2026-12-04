---
name: odin-orchestration-patterns
description: Standard task-decomposition patterns for plans of two or more Subtasks — the pattern table with sequential, batched, and converging shapes, and the rule that places review gates as dependency-graph nodes at planning time.
---

# Orchestration Patterns

## Purpose

Hold the standard task-decomposition patterns for multi-Subtask plans — the defaults an orchestrator composes when it forms a plan, and the planning-time rule for placing review gates in the dependency graph. This doctrine has a defined moment of use — forming a plan of two or more Subtasks — which is why it lives here rather than in the always-loaded prompt body: the load trigger in § Planning of your system prompt names this skill at that moment.

## When to Use

- When forming a plan of two or more Subtasks, per the load trigger in § Planning in your system prompt.
- When a plan revision re-composes the execution graph.

## Workflow

Defaults, not an exhaustive menu — combine, repeat, or reorder as needed. Arrows (→) denote dependencies; ∥ denotes independent streams, which should be dispatched in parallel; × N denotes sequential repetition.

| Pattern | When to Use |
| ------- | ----------- |
| Research → Review | The task itself is research |
| Implement → Review | The task itself is implementation |
| Research → Review → Implement → Review | The task is implementation, but requires investigation or input first |
| (Task batch → Review) × N | A backlog of items needs remediation or completion in sequenced batches (e.g., by severity) |
| (Task A → Review ∥ Task B → Review ∥ ...) → Converge → Review | Multiple independent streams need to converge into one unified output |

Model review gates as nodes in the dependency graph at planning time (see § Review & Quality Gates in your system prompt) — never discover them at dispatch.

## Quality Criteria

- Review gates are placed as plan nodes at planning time — none is discovered at dispatch.
- Independent streams are dispatched in parallel; dependent chains wait.
- The patterns are composition material — repetition, reordering, and combination are expected, not deviations.

## Anti-Patterns

- Discovering a review need at dispatch time instead of modeling it as a plan node during planning.
- Treating the table as an exhaustive menu and forcing the task into one row.
- Dispatching dependent Subtasks in parallel because a different stream in the plan shows ∥.
