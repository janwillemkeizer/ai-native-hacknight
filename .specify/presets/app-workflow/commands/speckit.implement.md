---
description: "Project implementation workflow addendum"
---

<!-- BEGIN app-workflow:implement -->
## App Workflow Addendum

Implementation must follow `.specify/project/policy.yml`.

Project implementation requirements:

1. Execute tasks sequentially unless a human explicitly approves parallel execution, and mark each task complete only after its verification has run.
2. Mandatory `[Review]` tasks in `tasks.md` are real gates. Stop, perform the review, resolve or explicitly defer every finding, and only then mark the review task complete.
3. Verification tasks require evidence. For UI changes, verify in browser and capture/inspect screenshots of affected sections before claiming completion; store referenced logs/screenshots/output snippets under `docs/features/{spec}/verification/` when tasks.md or quickstart.md asks for them.
4. Run `scripts/speckit/validate.sh` after implementation as the mandatory `app-policy` validation hook.
5. Keep upstream Spec Kit mechanics intact. Project policy belongs in `app-workflow`, `app-policy`, validators, or Claude hooks, not in core scripts.
<!-- END app-workflow:implement -->
