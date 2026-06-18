# ai-native-hacknight

Companion repository for the talk **"Working effectively & efficiently with AI — the Feature
Development Edition: how I tame Claude Code with Spec Kit."**

👉 **Start here: [`docs/working-effectively-with-ai.md`](docs/working-effectively-with-ai.md)** —
the full slide deck. Every `📎` link in the deck resolves to a real file in this repo.

## What this is

The deck argues one idea: **an LLM is a brilliant developer with amnesia** — so you don't get a
smarter agent, you *engineer its context* so the right knowledge is in front of it at the right
moment (persistent, just-in-time, decision-time).

This repo is the **real machinery behind that talk**, extracted from a private production project
(a korfbal referee-appointment system: Spring Boot 4 / Angular 21 / Keycloak / TimeFold). It is a
**curated, faithful slice** — the artifacts are unedited except for redacted local credentials and
removed dead pointers to private docs (see [Redactions](#redactions)). The domain references
(referees, games, Keycloak, TimeFold) are intentionally left intact: the whole point is that these
are *real* gates from a *real* codebase, not a sanitized demo.

## The three layers (from the deck)

| Layer | What | Where it comes from |
|---|---|---|
| **Claude Code** | the agent, hooks, `CLAUDE.md`, Explore, skills | the tool, out of the box |
| **Spec Kit** | `/speckit.*` commands, the spec → plan → tasks artifacts | an add-on you install |
| **My customizations** | the constitution's principles, `policy.yml`, the *content* of the hooks | **the work in this repo** |

Spec Kit gives the skeleton; the principles and gates that make it bite are the custom layer.

## What's in here

```
docs/working-effectively-with-ai.md         the talk (start here)
docs/features/149-throttle-knkv-backup-check/  a complete, real worked example
                                             (spec → plan → tasks → research → verification)
CLAUDE.md                                    standing project rules — the "persistent" context

.specify/                                    the Spec Kit customization layer
  memory/constitution.md                       the numbered principles every feature is bound by
  memory/research-library.md                   version-stamped framework research (just-in-time, persisted)
  presets/app-workflow/                         bends the built-in workflow (commands + templates)
    addenda/                                     ← the single source: my addenda to upstream commands
    commands/  templates/                        ← rendered outputs (don't edit by hand)
  extensions/app-policy/                        adds new commands + before_plan/after_tasks/after_implement hooks
  project/policy.yml                            machine-checkable project policy
  templates/  scripts/bash/                     stock Spec Kit scaffolding

.claude/
  commands/speckit*.md                         the /speckit.* slash commands
  skills/speckit-*/                             the subagents each phase drives
  hooks/                                        the decision-time enforcement (the "sticky notes")
    check-code-review-checkpoint.sh              blocks Stop on open reviews / unresolved findings
    check-no-skipped-tasks.sh                    blocks silently skipped tasks
    (+ the rest of the project's hook set, for completeness)

scripts/speckit/render.sh                    regenerates commands/templates from the addenda single source
quality/pmd-ruleset.xml                      the zero-tolerance PMD ruleset (a "checkable" gate)
apps/frontend/{angular.json,eslint.config.js}  CSS + TS budgets, no-console — build-failing gates
```

## How to read it

1. **The deck** — `docs/working-effectively-with-ai.md`. Follow its `📎` links into the files below.
2. **Persistent context** — `CLAUDE.md` and `.specify/memory/constitution.md` (the rules that are
   *always* loaded).
3. **The workflow** — `.specify/presets/app-workflow/addenda/` (my additions to specify/plan/tasks/
   implement) and the templates they render into.
4. **Decision-time gates** — `.claude/hooks/`, especially the two the deck calls out.
5. **A real feature, end to end** — `docs/features/149-throttle-knkv-backup-check/` is the worked
   example the deck tells the "every gate is a scar" story about.

## Run it yourself

The customization is single-sourced: the canonical text lives in
`.specify/presets/app-workflow/addenda/*.md`, and `scripts/speckit/render.sh` injects it into the
consuming commands/skills/templates between markers. To regenerate after editing an addendum:

```bash
bash scripts/speckit/render.sh
```

Using the workflow itself requires [Claude Code](https://claude.com/claude-code) and
[Spec Kit](https://github.com/github/spec-kit) installed in a project. This repo is meant to be
**read and adapted**, not run as a standalone app — it's the rules layer, not the application.

## Redactions

This is a faithful copy with two kinds of cleaning only:

- **Local dev credentials removed** — the test-credential block and a Keycloak admin-token snippet
  were redacted (`CLAUDE.md`, `.specify/memory/research-library.md`). They were local-only defaults,
  never production secrets.
- **Dead pointers removed** — `CLAUDE.md` originally linked to `docs/reference/*` deep-dives and
  `ops/scripts/*` that live in the private repo and aren't shipped here; those navigation pointers
  were stripped. The rules themselves are unchanged.

## License

[MIT](LICENSE) © 2026 Jan Willem Keizer.
