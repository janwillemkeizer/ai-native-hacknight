---
description: "Project specification workflow addendum"
---

<!-- BEGIN app-workflow:specify -->
## App Workflow Addendum

This project uses `.specify/project/policy.yml` as the machine-checkable source of workflow policy.

Before writing or updating a specification:

1. Explore the existing codebase first. Identify related domain entities, services, UI surfaces, tests, configuration, and integration points before choosing scope.
2. If the feature touches Keycloak authentication/session/token behavior or TimeFold solver behavior, inspect the matching local source tree (`keycloak/` or `timefold-solver/`) and record the relevant file-level findings.
3. Use `.specify/memory/constitution.md` as the governing principles source and `.specify/memory/research-library.md` as reusable project context.
4. Keep the specification user- and business-facing and technology-agnostic. Do not encode implementation details that belong in `plan.md`, unless the user explicitly asks for implementation constraints in the spec.
5. Default feature documents to `.specify/project/policy.yml` `specs.feature_root`, currently `docs/features`, unless the user explicitly provides `SPECIFY_FEATURE_DIRECTORY`.
6. Do not duplicate Spec Kit branch or feature-directory mechanics in the prompt. Use the upstream script/frontmatter behavior.
7. Treat `.specify/memory/constitution.md` as project-owned. Upstream constitution template changes are review inputs only.
<!-- END app-workflow:specify -->
