# Coding standards

Rules enforced during code review. Mechanical parts are checked by `scripts/check-skills.ps1`.

## Internal skill names

- Use `cinema-<verb>`: exactly two words, lowercase, one hyphen — `cinema-crawl`, not `cinema-crawl-source`.
- Keep names unique against the globally installed skills. Prefer a verb that names the pipeline step.
- A rename updates the facade, the spec and every ticket mentioning the name in the same change.

## User dialogs

- Internal skills collect parameters from the user themselves: ask which setting to change, offer choices, propose a sensible default.
- Never ask the user for config keys or `ключ: значение` pairs. Show a key only as a hint beside its Russian label.
- The facade passes intent and context, not ready-made parameter values.
- User-facing text is Russian; skill identifiers and config keys are English.

## Thin facade

- The facade only selects the mode, passes intent and context, forwards results step by step and collects errors.
- Crawling, page parsing, metadata extraction, criteria and ranking belong to internal skills.
