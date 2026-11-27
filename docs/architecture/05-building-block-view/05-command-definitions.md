# 5.1.4 Blackbox Command Definitions

_Part of [Yggdrasil — Architecture (arc42)](../README.md) · [§5](README.md)._

**Purpose and responsibility.** Eight slash commands — `research`, `architect`, `tdd`, `engineer`, `deliberate`, `remember`, `dream`, `forget` — each a Markdown file that routes the user's arguments to a named Odin mode and directs it to load one workflow skill (`commands/yggdrasil/*.md`, directory listing; `commands/yggdrasil/research.md:1-13`; `commands/yggdrasil/tdd.md:1-13`).

**Provided interface — the command definition contract** (quoted for `/yggdrasil/research`, `commands/yggdrasil/research.md:1-13`): frontmatter `description: "arg: topic, required"`, `agent: yggdrasil/odin-interactive` (the v2 path-derived ID of the installed `agents/yggdrasil/odin-interactive.md`), `subagent: false` (force the current session); body with a one-line description of the workflow and its cost ("expect to wait"), `Topic: $ARGUMENTS`, and the directive "Load the `odin-research-workflow` skill and execute the Research workflow defined there on the topic above." `/yggdrasil/tdd` follows the same contract with `description: "arg: objective, required — the bounded change to implement test-first and land as reviewed commits"`, `Objective: $ARGUMENTS`, and the directive to load `odin-tdd-workflow` (`commands/yggdrasil/tdd.md:1-13`).

**Required interfaces.** OpenCode command dispatch and the named Odin mode; in Odin, a command is an unconditional invoke per the § Workflows trigger table (`agents/odin-autonomous.md:168-188`); in Interactive mode the five workflow commands — `/yggdrasil/deliberate`, `/yggdrasil/research`, `/yggdrasil/architect`, `/yggdrasil/tdd`, `/yggdrasil/engineer` — fire their workflows immediately with no further checks (`agents/odin-interactive.md:262`). Validator Check 8 asserts well-formed frontmatter and templates (`scripts/README.md:74`).

**Invariant.** In Autonomous mode no command is routed to Odin, so no workflow can be command-triggered there (`agents/odin-autonomous.md:266`).
