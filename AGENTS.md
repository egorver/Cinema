## Agent skills

### Coding standards

See `CODING_STANDARDS.md` at the repo root. Mechanical checks live in `scripts/check-skills.ps1` and run in CI.

### Skill authoring

Internal skills must be model-invoked so the facade can call them; see `SKILL-MECHANICS.md` in the global `writing-for-agents` skill.

### Issue tracker

Issues and specs live as local markdown files under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Five canonical triage roles plus a `done` status marker. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Code review

Reviews run on the working tree before committing: the scope is the diff against `HEAD` (`git diff HEAD`), including untracked files. No fixed point or committed diff is required.
