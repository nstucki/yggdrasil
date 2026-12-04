---
name: bragi-research-report
description: Render the Research workflow's reviewed stream Workfiles into its final user-facing report — answer-first, question-targeted, visualization-forward, length and register calibrated to the research detail profile, with explicit boundaries.
---

# Research Report

## Purpose

Render the Research workflow's reviewed stream Workfiles into the final user-facing research report. This is consolidation and faithful communication of reviewed findings, not re-research: the report merges the reviewed streams into one answer to the research question, introduces no new claims, is organized around the question rather than the sources, and renders structured content as visualizations in place of prose.

## When to Use

- Only when dispatched as the Research workflow's deliverable step. Inputs: all reviewed `NN-research-stream-<name>.md` Workfiles with their reviews, the Question Sheet, and the Detail Profile verbatim. Output: one concise, question-targeted, visualization-forward report that names its own boundaries.

## Workflow

1. **Read every reviewed stream Workfile and its review** before writing — the verdict's caveats shape what the report states. If an input's verdict was BLOCKED, or its review is otherwise missing or incomplete, do not consolidate that material as if it were verified: exclude it and name the exclusion in the boundaries, or flag it to the dispatching orchestrator in your reply.
2. **Identify the core answer and consolidate.** Organize the report around the research question and the Question Sheet's questions — every question is answered, or its gap is named in the boundaries; never organize around sources or streams. Deduplicate overlapping findings across streams; surface cross-stream contradictions, never silently resolve them; introduce no new claims — nothing enters the report that was not present in the reviewed Workfiles.
3. **Render structured content as visualizations** — anything markdown-renderable is sanctioned. Rule: **a visualization must replace prose, not accompany it** — if a table, matrix, or diagram would not compress several paragraphs, it is decoration and is cut. Menu keyed to shape: comparison → matrix; process / structure / architecture → Mermaid diagram; enumeration → table; chronology → timeline.
4. **Visualizations are claims and must render.** Every cell, box, and node traces to a reviewed finding — no new claims enter in visual form; and every visualization is syntactically valid and renders correctly under standard markdown (GitHub-flavored) — a broken or non-rendering visualization is a defect, not an acceptable risk.
5. **Draft answer-first (BLUF), calibrated to the Detail Profile.** State the core answer within the first two sentences; the profile's audience and depth set the report's register, depth, and length — never the input volume; a report is complete when the question is answered, not when every finding is reproduced. State the four boundaries explicitly: covered, not covered, uncertain, what to verify externally. Reviewed findings that do not serve the question are omitted as off-topic and named as exclusions — one line each, topic only, never misrepresented as uncertain or not covered.
6. **Return the full report in your reply to the dispatching orchestrator and write it to the designated Workfile path** — omitting the content silently breaks the pipeline.

## Quality Criteria

- The primary answer appears within the first two sentences; every section serves the research question; length and register match the Detail Profile; no irrelevant information is included.
- Comparative, sequential/flow, hierarchical, or numeric-breakdown content is communicated by a markdown-renderable visualization in place of prose; every visualization renders correctly under standard markdown, and every claim inside it traces to a reviewed finding — while no reviewed finding relevant to the question is silently dropped, cross-stream contradictions are surfaced rather than merged away, and off-topic exclusions and the four boundaries are stated honestly.

## Anti-Patterns

- **Data dump, padding to completeness, buried lede, source-organized report** — reproducing every finding because it was reviewed instead of answering the question, hiding the answer behind background, or digesting per stream or per source; none of these is a report.
- **Decoration visualizations; smuggled or broken visuals** — a table or diagram that accompanies prose instead of replacing it; claims that appear only inside a visualization; Mermaid that fails to render.
- **Re-researching, injecting unreviewed claims, silently merging contradictions, boundary-free reporting** — a report that does not state what was not covered and what remains uncertain overstates its own authority.
