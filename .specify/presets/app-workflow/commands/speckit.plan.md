---
description: "Project planning workflow addendum"
---

<!-- BEGIN app-workflow:plan -->
## App Workflow Addendum

Use `.specify/project/policy.yml`, `CLAUDE.md`, and `.specify/memory/constitution.md` as project governance inputs.

Project planning requirements:

1. Run `scripts/speckit/validate.sh` before planning as the mandatory `app-policy` validation hook.
2. Consult `.specify/memory/research-library.md` before making new documentation or MCP research calls.
3. Use current framework documentation when a feature depends on library/API behavior that may have changed.
4. Complete call-site impact analysis for any change to existing behavior, including cache/shared-state changes, method signature changes, async behavior, service boundary changes, or changed method semantics.
5. For UI work, follow the current app design system: hand-rolled Angular CDK primitives, `@lucide/angular` icons, and SCSS design tokens on the coordinator frontend. Do not introduce a separate component library unless the feature scope explicitly approves it.
6. Treat `.specify/memory/constitution.md` as project-owned. Upstream constitution template changes are review inputs only.
7. Agent-context update means ONLY: update the plan reference between the `<!-- SPECKIT START -->` and `<!-- SPECKIT END -->` markers in `CLAUDE.md`. Do NOT run `.specify/scripts/bash/update-agent-context.sh` and do NOT append `## Active Technologies` or `## Recent Changes` sections — per-feature stack context belongs in the feature's `plan.md` Technical Context. The CLAUDE.md drift linter fails the build if those sections reappear.
8. Complete the Touched-File Health Audit in `plan.md` for every existing file the plan modifies (line count + grep count of the pattern being added). Adding a 3rd or later instance of a pattern in one file requires the extract-first disposition: extract the shared helper (pinning current behavior with tests), migrate the existing copies, and implement the feature via the helper. Never plan a change as "mirror the existing pattern exactly" when two or more copies already exist, and never count "no existing methods change" as a virtue when the addition duplicates them.
<!-- END app-workflow:plan -->
