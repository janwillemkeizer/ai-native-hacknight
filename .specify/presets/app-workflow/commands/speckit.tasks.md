---
description: "Project task workflow addendum"
---

<!-- BEGIN app-workflow:tasks -->
## App Workflow Addendum

Task generation must follow `.specify/project/policy.yml`.

Project task requirements:

1. Unit test tasks are required for behavior changes. Backend behavior uses JUnit/Spring Boot tests; frontend behavior uses the Angular test setup already present in the repo.
2. E2E tasks are included only when the specification defines a Single Point of Failure (SPOF) journey.
3. Every user-story phase must include a `[Review]` task before the next story phase.
4. If `plan.md` includes call-site impact inventory rows, each affected caller/mutation/semantic guarantee must map to a concrete task.
5. Do not generate parallel execution markers as the default project workflow. Execute tasks sequentially unless a human explicitly chooses otherwise.
6. Run `scripts/speckit/validate.sh` after writing tasks.md as the mandatory `app-policy` validation hook.
7. Never generate a task that says "mirror/follow the existing X pattern exactly" when that pattern already has two or more instances in the target file. Generate the extract-first task from the plan's Touched-File Health Audit instead, ordered before the dependent feature task, and cover every extract-first disposition row in `plan.md` with at least one task.
<!-- END app-workflow:tasks -->
