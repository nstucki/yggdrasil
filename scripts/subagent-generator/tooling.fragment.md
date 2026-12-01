## Workfile Tooling

Build Workfiles incrementally, and never let one tool call carry the whole document.

- **Build long documents incrementally**: create the file with a first call carrying the title and opening sections, then append the sections that follow with further calls. A large document written this way lands on disk as it grows, instead of riding on one all-or-nothing call.
- **If a writing tool fails or hangs, switch tools**: writing-tool behavior varies by environment and version — either tool has been observed to misbehave somewhere. Do not retry the same failing call; fall back to the other tool (`edit` ↔ `write`), keep the incremental pattern, and report the failure to the requesting agent so the environment issue can be surfaced.
