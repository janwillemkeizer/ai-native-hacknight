---

description: "Task list template for feature implementation"
---

# Tasks: [FEATURE NAME]

**Input**: Design documents from `/docs/features/[###-feature-name]/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: Unit tests are required for behavior changes. E2E tests are generated only when `spec.md` defines a SPOF journey.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [Story] Description`

- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Single project**: `src/`, `tests/` at repository root
- **Web app**: `backend/src/`, `frontend/src/`
- **Mobile**: `api/src/`, `ios/src/` or `android/src/`
- Paths shown below assume single project - adjust based on plan.md structure

<!--
  ============================================================================
  IMPORTANT: The tasks below are SAMPLE TASKS for illustration purposes only.

  The __SPECKIT_COMMAND_TASKS__ command MUST replace these with actual tasks based on:
  - User stories from spec.md (with their priorities P1, P2, P3...)
  - Feature requirements from plan.md
  - Entities from data-model.md
  - Endpoints from contracts/

  Tasks MUST be organized by user story so each story can be:
  - Implemented independently
  - Tested independently
  - Delivered as an MVP increment

  DO NOT keep these sample tasks in the generated tasks.md file.
  ============================================================================
-->

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [ ] T001 Create project structure per implementation plan
- [ ] T002 Initialize [language] project with [framework] dependencies
- [ ] T003 Configure linting and formatting tools

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

Examples of foundational tasks (adjust based on your project):

- [ ] T004 Setup database schema and migrations framework
- [ ] T005 Implement authentication/authorization framework
- [ ] T006 Setup API routing and middleware structure
- [ ] T007 Create base models/entities that all stories depend on
- [ ] T008 Configure error handling and logging infrastructure
- [ ] T009 Setup environment configuration management

**Checkpoint**: Foundation ready - user story implementation can now begin

---

## Phase 3: User Story 1 - [Title] (Priority: P1) 🎯 MVP

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 1 (required for behavior changes)

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [ ] T010 [US1] Contract test for [endpoint] in tests/contract/test_[name].py
- [ ] T011 [US1] Integration test for [user journey] in tests/integration/test_[name].py

### Implementation for User Story 1

- [ ] T012 [US1] Create [Entity1] model in src/models/[entity1].py
- [ ] T013 [US1] Create [Entity2] model in src/models/[entity2].py
- [ ] T014 [US1] Implement [Service] in src/services/[service].py (depends on T012, T013)
- [ ] T015 [US1] Implement [endpoint/feature] in src/[location]/[file].py
- [ ] T016 [US1] Add validation and error handling
- [ ] T017 [US1] Add logging for user story 1 operations

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

---

## Phase 4: User Story 2 - [Title] (Priority: P2)

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 2 (required for behavior changes)

- [ ] T018 [US2] Contract test for [endpoint] in tests/contract/test_[name].py
- [ ] T019 [US2] Integration test for [user journey] in tests/integration/test_[name].py

### Implementation for User Story 2

- [ ] T020 [US2] Create [Entity] model in src/models/[entity].py
- [ ] T021 [US2] Implement [Service] in src/services/[service].py
- [ ] T022 [US2] Implement [endpoint/feature] in src/[location]/[file].py
- [ ] T023 [US2] Integrate with User Story 1 components (if needed)

**Checkpoint**: At this point, User Stories 1 AND 2 should both work independently

---

## Phase 5: User Story 3 - [Title] (Priority: P3)

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 3 (required for behavior changes)

- [ ] T024 [US3] Contract test for [endpoint] in tests/contract/test_[name].py
- [ ] T025 [US3] Integration test for [user journey] in tests/integration/test_[name].py

### Implementation for User Story 3

- [ ] T026 [US3] Create [Entity] model in src/models/[entity].py
- [ ] T027 [US3] Implement [Service] in src/services/[service].py
- [ ] T028 [US3] Implement [endpoint/feature] in src/[location]/[file].py

**Checkpoint**: All user stories should now be independently functional

---

[Add more user story phases as needed, following the same pattern]

---

## Phase N: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [ ] TXXX Documentation updates in docs/
- [ ] TXXX Code cleanup and refactoring
- [ ] TXXX Performance optimization across all stories
- [ ] TXXX Additional unit tests in tests/unit/
- [ ] TXXX Security hardening
- [ ] TXXX Run quickstart.md validation

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion
  - User stories proceed sequentially in priority order (P1 -> P2 -> P3) unless a human explicitly replans the work
- **Polish (Final Phase)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Can start after Foundational (Phase 2) - May integrate with US1 but should be independently testable
- **User Story 3 (P3)**: Can start after Foundational (Phase 2) - May integrate with US1/US2 but should be independently testable

### Within Each User Story

- Tests (if included) MUST be written and FAIL before implementation
- Models before services
- Services before endpoints
- Core implementation before integration
- Story complete before moving to next priority

### Sequential Project Workflow

- Execute tasks in task ID order unless a human explicitly replans the work.
- Keep each story independently testable before moving to the next story.
- Add a review checkpoint before crossing into the next story phase.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently
5. Deploy/demo if ready

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → Deploy/Demo (MVP!)
3. Add User Story 2 → Test independently → Deploy/Demo
4. Add User Story 3 → Test independently → Deploy/Demo
5. Each story adds value without breaking previous stories

## Notes

- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
---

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
