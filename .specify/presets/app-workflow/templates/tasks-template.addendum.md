<!-- BEGIN app-workflow:tasks-rules -->
## App Workflow Task Rules

- Unit tests are required for behavior changes.
- E2E tests are only generated when `spec.md` defines a SPOF journey.
- Add one `[Review]` task at the end of every user-story phase.
- Every call-site impact row in `plan.md` must be covered by at least one task.
- Never write a task as "mirror/follow the existing pattern exactly" when two or more copies
  of that pattern already exist in the target file — generate the extract-first task from the
  plan's Touched-File Health Audit instead, ordered before the dependent feature task.
- Every extract-first disposition row in `plan.md` must be covered by at least one task.
- Do not add parallel execution markers by default.

## `[Review]` Findings Convention

Every `[Review]` task in `tasks.md` MUST be followed by an indented `Findings:` block that captures every issue surfaced by the reviewer, with an explicit resolution status. This block is durable storage for review outcomes — without it, minor findings get noted in chat and forgotten (the very failure mode this convention exists to prevent).

Format (two-space indentation under the `[Review]` task):

```markdown
- [x] T012 [US1] [Review] Code review of US1
  Findings (review on 2026-05-23):
  - [x] [Critical] processEvent stall on uncaught exception — fixed (KnkvTenantSyncQueue.drainOne try/finally)
  - [x] [Important] TaskScheduler rejection unhandled — fixed (tryScheduleNextDrain)
  - [x] [Minor] Magic numbers for attempt counts — fixed (constants on event record)
  - [/] [Minor] Defensive log for unexpected attempt values — deferred: MAX_ATTEMPTS=2 makes this unreachable
```

**Row states**:
- `[x]` — finding addressed (code change, doc change, test change)
- `[/]` — deferred with rationale on the same line (must explain why not now)
- `[ ]` — open; the `[Review]` task MUST NOT be marked `[x]` while any row is `[ ]`

**Empty Findings block**: when a review surfaces nothing (rare), still write `Findings (review on YYYY-MM-DD): none.` — the hook is satisfied by absence of `[ ]` rows, but an explicit "none" prevents ambiguity about whether the review actually ran.

**Enforcement**: `.claude/hooks/check-code-review-checkpoint.sh` scans every checked `[Review]` task for open `[ ]` rows in its Findings block and blocks the Stop event when it finds any. Failure to include a Findings block under a checked `[Review]` is a separate warning.

**Review-prompt requirement**: when dispatching the code-reviewer agent, the prompt MUST instruct the reviewer to output a final fenced section that maps 1:1 onto the Findings block rows, so the model can paste them in verbatim. See CLAUDE.md § Mandatory Code Reviews for the exact prompt fragment.

**Pattern-accretion check**: the review prompt MUST also instruct the reviewer to answer: "Does this diff add another instance of a pattern that already appears two or more times in the touched files?" A 3rd+ copy is a finding even when `plan.md` prescribed it — a diff that looks *consistent* with nine existing copies is how ten copies happen (2026-06-12 refactors). Diff-scoped review is structurally blind to accumulated duplication; this question is the corrective.

## Pre-Existing Problems Convention

When a task or finding row references something pre-existing (a bug, a failing test, a PMD violation, an ESLint warning, a deprecated API, anything observed in the codebase that wasn't introduced by the current branch), the row MUST carry one of three inline resolution tokens. "Noted and moved on" is not a valid state. See CLAUDE.md § Nothing Pre-Existing Is Accepted for the full rule.

**Tokens** (lowercase-`:` colon, on the same line as the claim):

- `Fix: <reference>` — addressed in this branch. Reference points to a commit, file, or regression test. **Default disposition for any pre-existing bug**.
- `Filed: <tracker reference>` — created a follow-up issue. Reference must be specific (e.g., `GitLab issue #312`, `TODO(149-followup) in src/X.java:42`).
- `Not-a-bug: <rationale>` — explicit determination the observation is a false positive or intentional design.

**Examples in a Findings block**:

```markdown
- [x] [Critical] OrganizationSettings.java — read-modify-write clobbers other columns — Fix: @DynamicUpdate on the entity (see OrganizationSettingsDynamicUpdateTest)
- [x] [Important] LegacyImporter.java:88 — pre-existing missing-validation issue (DoS via large payload) — Filed: GitLab issue #312 (security backlog, separate branch)
- [/] [Minor] OrganizationSettings.setClubId — pre-existing PMD null-check warning — Not-a-bug: column is nullable by design, null-check would defeat the contract
```

**Banned phrasings without a resolution token**:

- "pre-existing bug / issue / race / behaviour / condition / defect / problem / vulnerability"
- "not a regression"
- "not introduced by this change"
- "not introduced by us"
- "out of scope" (only valid when paired with `Filed:`)

The `.claude/hooks/check-code-review-checkpoint.sh` hook scans for these phrasings and blocks the Stop event if no resolution token accompanies them.
<!-- END app-workflow:tasks-rules -->
