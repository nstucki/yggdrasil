---
description: "arg: scope (required)"
agent: yggdrasil/odin-interactive
subagent: false
---

# Cleanup

Workspace cleanup request (destructive; runs the confirmed, reviewed deletion pipeline over stale `.yggdrasil-workspace/` task directories — never instant, never unconfirmed).

Requested scope: $ARGUMENTS

Execute the confirmed-deletion pipeline inline — no skill owns this flow, and no agent's permission array changes to serve it:

1. Dispatch Mimir to inventory `.yggdrasil-workspace/` read-only: list every task directory matching the requested scope as a deletion candidate with its identifying details (name, dates, size), excluding the current task's own directory — the active task is never a candidate by default.
2. Present the candidate list with its identifying details to the user and obtain explicit confirmation naming the exact directories to delete before any deletion is dispatched. The command invocation is intent, not confirmation.
3. If the user declines or gives no confirmation, delete nothing — stop and report that nothing was deleted.
4. Only on explicit confirmation, dispatch Brokk to delete exactly the confirmed directories — no other file access.
5. Dispatch Heimdall to review that exactly the confirmed scope was removed and nothing else.
6. Report the outcome to the user: the directories removed, or that nothing was deleted because confirmation was declined or absent.
