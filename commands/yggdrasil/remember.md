---
description: "arg: topic, optional (else current task)"
agent: yggdrasil/odin-interactive
subagent: false
---

# Remember

Memory promotion request (orchestrated, reviewed pipeline — not an instant write).

Subject: $ARGUMENTS

Load the `odin-memory-system` skill and execute the Remember (promotion) workflow defined there, passing the subject above (an empty subject is valid — the skill defines the empty-subject flow).
