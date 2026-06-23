# Copilot Instructions

## Project

`retrogames` is a project in early setup. No application code exists yet — development is driven through the **OpenSpec** workflow.

## OpenSpec Workflow

All planned work lives in `openspec/changes/<change-name>/`. Use the built-in skills to manage the full lifecycle:

| Skill | Trigger phrase | What it does |
|---|---|---|
| `openspec-propose` | "propose a change" / "I want to build X" | Creates a change with `proposal.md`, `design.md`, and `tasks.md` in one step |
| `openspec-apply-change` | "implement" / "apply" / "start working on X" | Implements tasks from a change, marking them complete as it goes |
| `openspec-explore` | "explore" / "think through X" | Thinking-partner mode: reads codebase, draws diagrams, never writes code |
| `openspec-archive-change` | "archive" / "done with X" | Moves completed change to `openspec/changes/archive/YYYY-MM-DD-<name>/` |

### OpenSpec CLI commands

```bash
openspec new change "<name>"                    # scaffold a new change
openspec list --json                            # list all active changes
openspec status --change "<name>" --json        # check artifact status
openspec instructions <artifact-id> --change "<name>" --json  # get artifact instructions
openspec instructions apply --change "<name>" --json          # get apply instructions
```

### Change directory layout

```
openspec/changes/<name>/
  .openspec.yaml      # change metadata (schema, state)
  proposal.md         # what & why
  design.md           # how
  tasks.md            # implementation checklist (- [ ] / - [x])
  specs/              # optional delta specs for this change
openspec/specs/       # canonical specs (synced from delta specs on archive)
openspec/changes/archive/  # completed changes
```

### Artifact build order

Artifacts have dependencies. Always run `openspec status --change "<name>" --json` to get the correct build order. `applyRequires` in the JSON lists the artifacts that must exist before implementation can start.

### Implementing tasks

- Read `contextFiles` from `openspec instructions apply --change "<name>" --json` before coding.
- Mark each task complete immediately after finishing it: `- [ ]` → `- [x]`.
- Keep changes scoped to one task at a time.

### Archiving

Before archiving, the skill checks for incomplete tasks and compares delta specs in `openspec/changes/<name>/specs/` against `openspec/specs/`. Sync is recommended but optional.
