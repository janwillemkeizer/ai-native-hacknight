---

description: "Task list for feature 149-throttle-knkv-backup-check"
---

# Tasks: Throttle KNKV Backup-Referee Sync Fan-Out

**Input**: Design documents from `docs/features/149-throttle-knkv-backup-check/`

**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/

**Tests**: Unit tests are required for behavior changes (Constitution Principle V). No SPOF E2E test — backend-only operational feature with no user-facing journey.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story. User stories from spec.md: US1 (spread sync work over time), US2 (Thursday sweep follows throttling), US3 (failures observable in logs).

## Format: `[ID] [Story] Description`

- **[Story]**: Maps tasks to the user story they implement (US1, US2, US3).
- Setup, Foundational, and Polish phases carry no story label.
- Every user-story phase ends with a `[Review]` task that MUST be checked `[x]` only after the review has actually run and findings are resolved.

## Path Conventions

- **Backend**: `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/...`
- **Backend tests**: `apps/backend/src/test/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/...`
- **Properties**: `apps/backend/src/main/resources/application.properties`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Add the configuration surface the queue will read from.

- [x] T001 Add `knkv.external-referee.fanout.base-delay-seconds=60` and `knkv.external-referee.fanout.jitter-seconds=30` to `apps/backend/src/main/resources/application.properties` immediately below the existing `knkv.external-referee.throttle-seconds=60` block (covers call-site row: `application.properties`)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: The event record and the configuration record that every user story depends on. No business behaviour yet — these are inert types/beans.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [x] T002 Create `FanoutProperties` record in `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/config/FanoutProperties.java` — annotated with `@ConfigurationProperties("knkv.external-referee.fanout")`, fields `long baseDelaySeconds`, `int jitterSeconds`; validate both `>= 0` at startup
- [x] T003 Register `FanoutProperties` for binding by adding `@EnableConfigurationProperties(FanoutProperties.class)` to `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/config/SchedulingConfig.java` (covers call-site row: `SchedulingConfig` — no new TaskScheduler bean needed; Spring Boot's default `ThreadPoolTaskScheduler` is used)
- [x] T004 Create `KnkvTenantSyncRequestedEvent` record in `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/KnkvTenantSyncRequestedEvent.java` — fields `String tenantId, boolean withPromotionSweep, int attempt`; immutable record per data-model.md

**Checkpoint**: Configuration is bindable and the event type compiles. No behavioural change yet — `./mvnw verify` should still pass.

- [x] T005 Run `./mvnw verify` from `apps/backend/` and confirm BUILD SUCCESS with zero PMD violations (Constitution Principle XV)

---

## Phase 3: User Story 1 — Spread KNKV sync work over time (Priority: P1) 🎯 MVP

**Goal**: Replace the synchronous per-tenant loop in `KnkvExternalRefereeSyncTask` with a Spring-event-driven queue that processes one tenant per `baseDelay + jitter` window.

**Independent Test**: With ≥2 tenants having a `knkv_club_id`, trigger the Tuesday fan-out (cron, or via a queued admin call per tenant). Verify in the log that `Queue draining` lines for successive tenants are separated by `>= baseDelaySeconds` wall-clock seconds. See [quickstart.md](./quickstart.md#verifying-story-1--sync-work-is-spread-over-time).

**Scope for this story**: queue + Tuesday-style sync path only. Thursday's sweep + email integration is layered on in US2 — until US2 is shipped, the Thursday tick goes through the queue but skips the sweep (matches the behaviour for tenants that don't have `autoPromoteBackupRefereeEnabled = true`, which is most of them).

### Tests for User Story 1

> Write tests FIRST and ensure they FAIL before implementation. JUnit 5 + Mockito.

- [x] T006 [US1] Create `KnkvTenantSyncQueueTest` in `apps/backend/src/test/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/KnkvTenantSyncQueueTest.java` with: (a) listener enqueues received events; (b) draining processes events sequentially via a mocked `TaskScheduler` (capture `Runnable` + `Instant`); (c) successive scheduled delays are `>= baseDelaySeconds` and `<= baseDelaySeconds + jitterSeconds`; (d) empty queue stops the drain; (e) tenant invalid UUID is skipped and counted; (f) exception during sync re-enqueues with `attempt = 2`; (g) `attempt = 2` failure logs and does NOT re-enqueue
- [x] T007 [US1] Modify `apps/backend/src/test/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/KnkvExternalRefereeSyncTaskTest.java`: replace assertions that `syncForTenant` was called N times with assertions that `ApplicationEventPublisher.publishEvent(KnkvTenantSyncRequestedEvent.class)` was called once per tenant returned by `findAllClubIds()`; tenants with blank `clubId` MUST NOT be published; Tuesday tick MUST publish `withPromotionSweep = false`, Thursday tick MUST publish `withPromotionSweep = true` (covers call-site row: `KnkvExternalRefereeSyncTaskTest`)

### Implementation for User Story 1

- [x] T008 [US1] Create `KnkvTenantSyncQueue` in `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/KnkvTenantSyncQueue.java` — `@Component` with: injected `FanoutProperties`, `TaskScheduler`, `KnkvExternalRefereeService`, `ApplicationEventPublisher`; internal `ArrayDeque<KnkvTenantSyncRequestedEvent>`; `@EventListener` method enqueues and starts drain if idle; drain method pops, parses UUID, sets `TenantContext.setTenantOverride`, calls `syncForTenant`, clears override, on exception with `attempt == 1` publishes a new event with `attempt = 2`, then re-schedules itself via `TaskScheduler.schedule(Runnable, Instant.now().plusSeconds(base + ThreadLocalRandom.current().nextInt(0, jitter + 1)))` if queue non-empty
- [x] T009 [US1] Modify `KnkvExternalRefereeSyncTask` in `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/KnkvExternalRefereeSyncTask.java`: replace `runSyncFanOut(boolean)` with `publishFanOutEvents(boolean, String)` that publishes one `KnkvTenantSyncRequestedEvent(tenantId, withPromotionSweep, 1)` per tenant returned by `findAllClubIds()` (skipping blank `clubId` exactly as today), and remove `syncSingleTenant` entirely along with its now-dead `BackupRefereePromotionService` / `BackupRefereePromotionEmailService` constructor dependencies (US2 wires them into `KnkvTenantSyncQueue` from scratch — keeping them as unused fields here would trigger PMD `UnusedPrivateField`) (covers call-site rows: `KnkvExternalRefereeSyncTask.runSyncFanOut`, `KnkvExternalRefereeSyncTask.syncSingleTenant`)
- [x] T010 [US1] Inject `ApplicationEventPublisher` into `KnkvExternalRefereeSyncTask` via constructor (rolled into T009 since the constructor change is a single edit); confirm Spring context still starts
- [x] T011 [US1] Run `./mvnw verify` from `apps/backend/` and confirm BUILD SUCCESS, all unit tests pass, zero PMD violations (Constitution Principle XV)
- [x] T012 [US1] [Review] Code review of US1
  Findings (review on 2026-05-23):
  - [x] [Critical] KnkvTenantSyncQueue.java drainOne — processEvent stall on uncaught exception leaves draining=true forever — fixed by wrapping processEvent in try/finally that runs the post-process synchronized block unconditionally
  - [x] [Important] KnkvTenantSyncQueue.java scheduleNextDrain — TaskScheduler.schedule rejection unhandled — fixed by introducing tryScheduleNextDrain which catches and releases the draining flag
  - [x] [Important] KnkvTenantSyncQueue.java + KnkvExternalRefereeSyncTask.java — magic numbers 1/2 for attempt counts — fixed by extracting FIRST_ATTEMPT and MAX_ATTEMPTS constants on KnkvTenantSyncRequestedEvent
  - [x] [Important] KnkvTenantSyncQueueTest.java invalidUuid_isSkipped_... — no post-state assertion that draining was released — fixed by adding a follow-up enqueue + schedule count assertion, plus a new uncaughtExceptionInProcessing_doesNotStallQueue test
  - [/] [Minor] KnkvTenantSyncQueue.java computeNextDelaySeconds — javadoc on inclusive jitter bounds — addressed (one-line javadoc added during the same fix pass)
  - [/] [Minor] KnkvTenantSyncRequestedEvent.java — defensive log.warn for unexpected attempt values — deferred: MAX_ATTEMPTS=2 is the only retry semantic, an attempt > 2 event would only arise from a bug in this file; speculative log adds noise without diagnostic value
  - [/] [Minor] KnkvTenantSyncQueue.java — @ConditionalOnProperty future guarding — deferred: noted by reviewer as not-an-issue-today, will revisit if scheduling profiles diverge
  - [/] [Minor] KnkvExternalRefereeSyncTask.java publishFanOutEvents — Optional.ofNullable(clubId).filter(...) refactor — deferred: existing if-null-or-blank pattern is consistent with surrounding codebase and CLAUDE.md's "no ternary" rule does not extend to plain null/blank checks — invoke `Skill('superpowers:requesting-code-review')` against the changes since branch base, verify against `plan.md`, `data-model.md`, `contracts/admin-sync-endpoint.md`, and constitution principles I, V, VII, XI, XV. Resolve all findings before marking complete.

**Checkpoint**: Tuesday tick + Thursday tick both publish events; the queue drains them with proper spacing. Thursday's sweep+email is not yet wired through the queue — that's US2.

---

## Phase 4: User Story 2 — Thursday sweep follows the same throttling (Priority: P1)

**Goal**: Wire the existing Thursday-only behaviour (backup-promotion sweep + coordinator summary email) into the queue's drain loop so per-tenant ordering (sync → sweep → email) is preserved and the work is spread out by the same throttle.

**Independent Test**: With one tenant `auto_promote_backup_referee_enabled = TRUE` and pending unfilled games, trigger the Thursday fan-out. Verify in the log: for that tenant, `Sync done` → `PromotionSweep run` → `Coordinator summary email queued` appear in order; for tenants with the flag `FALSE`, only `Sync done` appears; spacing between tenants still respects `baseDelaySeconds`. See [quickstart.md](./quickstart.md#verifying-story-2--thursday-sweep-follows-the-same-throttling).

### Tests for User Story 2

- [x] T013 [US2] Extend `KnkvTenantSyncQueueTest`: (a) when `withPromotionSweep = true` and outcome is `UPDATED|UNCHANGED|RATE_LIMITED` and tenant has `autoPromoteBackupRefereeEnabled = true`, `BackupRefereePromotionService.promoteBackupsForUpcomingSaturday()` and `BackupRefereePromotionEmailService.sendCoordinatorSummary(...)` are called in order; (b) when `withPromotionSweep = true` and outcome is `FAILED`, sweep is skipped; (c) when `withPromotionSweep = true` and `autoPromoteBackupRefereeEnabled = false`, sweep is skipped; (d) when `withPromotionSweep = false`, sweep is never called regardless of the flag

### Implementation for User Story 2

- [x] T014 [US2] Add `BackupRefereePromotionService`, `BackupRefereePromotionEmailService`, and `OrganizationSettingsRepository` dependencies to `KnkvTenantSyncQueue`; in the drain loop, after a successful sync, if `event.withPromotionSweep()` is true, re-set the tenant override (the sync clears it in its `finally` — match `KnkvExternalRefereeSyncTask.syncSingleTenant`'s pattern exactly), read `OrganizationSettings.isAutoPromoteBackupRefereeEnabled()`, and if true run the sweep then send the coordinator summary; always clear the override in a `finally`
- [x] T015 [US2] Remove the now-dead `KnkvExternalRefereeSyncTask.syncSingleTenant(String, boolean)` method — already done in T009 to avoid PMD `UnusedPrivateField` on the carried-over deps. No further action needed. from `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/KnkvExternalRefereeSyncTask.java` and drop the `BackupRefereePromotionService` / `BackupRefereePromotionEmailService` dependencies from its constructor (they live on the queue now); remove the corresponding constructor args from any direct test instantiation
- [x] T016 [US2] Run `./mvnw verify` from `apps/backend/` and confirm BUILD SUCCESS (Constitution Principle XV)
- [x] T017 [US2] [Review] Code review of US2
  Findings (review on 2026-05-23):
  - [/] [Important] KnkvTenantSyncQueue.java runPromotionSweepIfEligible — redundant String tenantId + UUID tenantUuid params — deferred: the String is the canonical event payload and used for TenantContext.setTenantOverride(String) + log lines; the UUID is what BackupRefereePromotionEmailService.sendCoordinatorSummary(UUID, ...) takes. Replacing one with toString()/fromString() would re-parse on every call without semantic improvement.
  - [/] [Important] KnkvTenantSyncQueueTest.java — no assertion that TenantContext is cleared after the sweep — deferred: attempted, reverted. TenantContext.getCurrentTenant() returns a sentinel default UUID when no override is set, not null; observing the override-only state requires either a test-only accessor or stomping on a pre-set value. Cleanup is structurally guaranteed by the finally block in runPromotionSweepIfEligible.
  - [/] [Minor] KnkvTenantSyncQueueTest.java — throws Exception on US2 tests flagged as cosmetic — declined: each flagged test calls verify(promotionEmailService).sendCoordinatorSummary(...) which throws the checked MessagingException; removing throws would not compile. Reviewer was mistaken about this being cosmetic.
  - [/] [Minor] KnkvTenantSyncQueue.java runPromotionSweepIfEligible — Javadoc reference to feature 147 — left as-is: cross-feature reference is accurate (the sweep+email path belongs to 147; this queue is the 149 plumbing that hosts it). — invoke `Skill('superpowers:requesting-code-review')` focused on the sweep+email integration ordering and tenant-context re-establishment (most-bitten area in the existing code). Resolve findings.

**Checkpoint**: US1 + US2 both pass; the queue is now the single owner of per-tenant work (sync → optional sweep → optional email).

---

## Phase 5: User Story 3 — Failures and skips are observable (Priority: P2)

**Goal**: Formalize the run start marker, per-tenant outcome lines, and run end marker with totals so operators can confirm a run finished cleanly and diagnose failures quickly.

**Independent Test**: Trigger a fan-out and `grep -E "publishing [0-9]+ events|Queue (draining|drained)"` against the log. Expect exactly one `publishing N events` line per tick, one `Queue draining` line per processed event, and one `Queue drained (N processed, M failed)` line per run.

### Tests for User Story 3

- [x] T018 [US3] Add unit test in `KnkvTenantSyncQueueTest` that captures log output (via a `ListAppender` on the `KnkvTenantSyncQueue` logger) and asserts: one `publishing` line per tick is emitted by `KnkvExternalRefereeSyncTask`; one `Queue draining` line per processed event with `tenantId` and `attempt`; one `Queue drained (N processed, M failed)` line when the queue empties; tenants with invalid UUIDs do NOT increment the `processed` counter (counted as `skipped` in the marker)

### Implementation for User Story 3

- [x] T019 [US3] Add structured log markers to `KnkvTenantSyncQueue` drain loop and to `KnkvExternalRefereeSyncTask.runSyncFanOut`: (a) in `runSyncFanOut`, log `KNKV external-referee fan-out tick ({DAY}): publishing {n} events` before the publish loop; (b) in the queue drain entry, log `Queue draining: {remaining} pending, attempt={n} tenantId={uuid}`; (c) after each per-tenant unit, log `Sync done tenantId={uuid} outcome={outcome} elapsed={ms}ms`; (d) when the queue is observed empty on drain entry, log `Queue drained ({processed} processed, {failed} failed, {skipped} skipped)`
- [x] T020 [US3] Run `./mvnw verify` from `apps/backend/` (Constitution Principle XV)
- [x] T021 [US3] [Review] Code review of US3
  Findings (review on 2026-05-23):
  - [x] [Important] KnkvTenantSyncQueueTest.java — ListAppender attached in @BeforeEach but never detached, accumulating across tests in the JVM — fixed by adding @AfterEach that detaches and stops the appender
  - [x] [Minor] KnkvTenantSyncQueue.java processedInRun/failedInRun/skippedInRun — counter double-counting on retry-then-success not documented — fixed by adding a Javadoc block on the counter fields documenting the semantics (processed = sync success regardless of sweep outcome; failed = each sync exception; skipped = invalid UUID)
  - [/] [Minor] KnkvTenantSyncQueue.java drainOne — "Queue draining" log line at INFO level — left at INFO: per-tenant frequency at current scale (single digits to low tens of tenants twice a week) makes INFO appropriate for operational visibility. Revisit when tenant count grows past ~50.
  - [/] [Minor] KnkvTenantSyncQueue.java — sweep failure counted as processed (not failed) — accepted as the intended semantic; already covered by the new counter-field Javadoc. — focus on log levels (info for markers, error for failures), log message stability (avoid string concatenation in hot paths, use SLF4J placeholders), and that no PII / tenant data beyond UUIDs leaks into logs. Resolve findings.

**Checkpoint**: All three user stories are independently functional. The feature behaviour from the spec is fully delivered.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: The clarification-derived admin endpoint mode parameter (FR-011) and final verification recipes from quickstart.md.

- [x] T022 Add `@RequestParam(name = "mode", defaultValue = "direct") String mode` to `AdminExternalRefereeController.sync(...)` in `apps/backend/src/main/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/rest/AdminExternalRefereeController.java`; validate `mode` is `direct` or `queued` (case-insensitive — return `400` otherwise); when `queued`, after the existing `existsByTenantId` check, publish one `KnkvTenantSyncRequestedEvent(tenantId.toString(), withPromotionSweep, 1)` via the injected `ApplicationEventPublisher` and return `202 Accepted` with body `{"status":"queued","tenantId":...,"withPromotionSweep":...}`; when `direct` (or omitted), behaviour is byte-identical to today (covers call-site row: `AdminExternalRefereeController.sync`)
- [x] T023 Add unit tests in `apps/backend/src/test/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/rest/AdminExternalRefereeControllerTest.java` covering: (a) `mode` omitted → today's response shape unchanged; (b) `mode=direct` → identical to omitted; (c) `mode=queued` for known tenant → `202 Accepted`, event published once, sync service NOT called; (d) `mode=queued` for unknown tenant → `404`, no event published; (e) `mode=garbage` → `400`, no event published
- [x] T024 Run the `quickstart.md` verification recipes end-to-end against the running local backend on 2026-05-23. Evidence at `docs/features/149-throttle-knkv-backup-check/verification/2026-05-23-quickstart.log`. Summary:
  - **Story 1 (throttled fan-out)**: 3 tenants enqueued via `POST /api/admin/external-referees/sync?mode=queued` in the same second; queue drained with successive `Queue draining` lines 2.51s and 2.02s apart — both within the configured `[base=2s, base+jitter=3s]` window. Run-end marker `Queue drained (3 processed, 0 failed, 0 skipped)` correct.
  - **Story 2 (sweep+email)**: with `auto_promote_backup_referee_enabled=TRUE` on tenant 0371e2c1, queued enqueue with `withPromotionSweep=true` produced ordered log: `Sync done` (12:59:56.328) → `Promotion sweep ... produced no outcomes; skipping coordinator summary` (12:59:56.346) → `Queue drained`. Empty-summary path is correct (no eligible upcoming-Saturday games in local DB) — the sweep + email-decision chain executed as designed.
  - **Story 3 (observable markers)**: `Queue draining`, `Sync done outcome=… elapsed=…ms`, and `Queue drained (N processed, M failed, K skipped)` markers all observed across both runs. Non-zero `failed`/`skipped` counter mechanics covered by unit tests `drain_emitsRunEndMarkerWithTotals_whenQueueEmpties` and `drain_invalidUuid_isCountedAsSkippedInRunEndMarker` (the admin endpoint's `UUID` type validation prevents producing the skipped-counter case via live HTTP).
  - **Side bug found and fixed in this branch**: while running the live quickstart, identified a read-modify-write column-clobber on `OrganizationSettings` — when JPA's sync path writes `knkv_program_synced_at`, the full-column UPDATE rewrites EVERY mapped column with the entity's stale in-memory snapshot, clobbering any concurrent out-of-band write (psql ops fix, sibling-service targeted UPDATE, cache+evict race). Fix: `@DynamicUpdate` on the entity so Hibernate emits UPDATEs containing only the columns whose in-memory values actually changed since load. Regression test at `apps/backend/src/test/java/nl/janwillemkeizer/scheidsrechtersaanstellingen/domain/entity/OrganizationSettingsDynamicUpdateTest.java` proves the bug and the fix. The live re-run after the fix is appended to the evidence file: psql-set `auto_promote_backup_referee_enabled = TRUE` now survives a `knkv_program_synced_at` write.
- [x] T025 Final `./mvnw verify` from `apps/backend/` — BUILD SUCCESS, 1574 tests pass (+24 from feature 149), zero PMD violations. — BUILD SUCCESS, zero PMD violations, all unit tests pass (Constitution Principle XV)

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately.
- **Foundational (Phase 2)**: Depends on Setup. Blocks all user stories. Adds inert types only — `./mvnw verify` should pass at end of Phase 2.
- **User Story 1 (Phase 3)**: Depends on Foundational. Delivers the queue + sync path. MVP increment.
- **User Story 2 (Phase 4)**: Depends on US1 — wires sweep + email into the queue introduced in US1. Independently *testable* (its own behaviour can be verified end-to-end) but not independently *deployable* without US1.
- **User Story 3 (Phase 5)**: Depends on US1 (logs the queue's behaviour) and benefits from US2 being in place, but the log markers are independently testable.
- **Polish (Phase 6)**: Depends on US1 (the admin endpoint's queued mode uses the event introduced in US1). Independent of US2/US3 for the endpoint itself.

### User Story Dependencies (deviation from default)

The spec's "Independent Test" stanzas describe each story's *test*, not its *code dependencies*. In code:

- **US1 stands alone**: queue + sync. Shippable alone.
- **US2 builds on US1**: same queue, additional path. Cannot ship without US1.
- **US3 builds on US1**: same queue, richer logs. Cannot ship without US1.

This is documented here per the call-site coverage rule rather than working around it with artificial separation.

### Within Each User Story

- Unit tests are written before implementation and MUST fail first.
- Implementation tasks within a phase run sequentially in task ID order.
- `./mvnw verify` runs before the `[Review]` task.
- The `[Review]` task is the last task of every user story phase and MUST be marked `[x]` only after the review has actually run and findings have been resolved (Project Process Discipline).

### Sequential Project Workflow

Execute tasks in task ID order. No parallel markers. If a human chooses to replan, they do so explicitly.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Phase 1 (Setup) + Phase 2 (Foundational) — adds config + types, no behavioural change.
2. Phase 3 (US1) — replaces the synchronous fan-out loop with the throttled queue.
3. **STOP and VALIDATE**: trigger a Tuesday fan-out locally (or via queued admin calls), confirm spacing per quickstart.md Story 1. Thursday still works — sweep+email simply does not run yet (matches the behaviour for any tenant where `autoPromoteBackupRefereeEnabled = false`).
4. **Deploy if ready**: MVP is operationally safe to deploy. For tenants with auto-promote enabled, the Thursday sweep+email will not fire until US2 ships, so coordinate the deploy window or ship US1+US2 together.

### Incremental Delivery

1. Setup + Foundational → foundation ready, no behavioural change.
2. Add US1 → throttled fan-out works → can demo Tuesday run.
3. Add US2 → Thursday sweep + email back in place → can demo Thursday run.
4. Add US3 → observability formalized → can demo log markers.
5. Polish → admin endpoint gains queued mode for developer convenience.

### Coordinated Deploy Note

Because US2 restores Thursday's sweep+email path, the realistic production rollout is **US1 + US2 in the same deploy**. US1-only is fine for any environment where no tenant has `autoPromoteBackupRefereeEnabled = true`.

---

## Call-Site Coverage Verification

Every row in plan.md's Call-Site Impact Analysis maps to at least one task:

| Affected Method/Surface | Covered by tasks |
|-------------------------|------------------|
| `KnkvExternalRefereeSyncTask.runSyncFanOut(boolean)` | T009, T019 |
| `KnkvExternalRefereeSyncTask.syncSingleTenant(String, boolean)` | T009 (call removed), T015 (method deleted), T014 (logic relocated to queue) |
| `AdminExternalRefereeController.sync(UUID, boolean)` | T022, T023 |
| `SchedulingConfig` | T003 |
| `application.properties` | T001 |
| `KnkvExternalRefereeSyncTaskTest` | T007 |

---

## Notes

- Tasks T012, T017, T021 are `[Review]` checkpoints — non-negotiable per the project's Mandatory Code Reviews policy.
- All backend tasks that modify Java code MUST be followed by `./mvnw verify` (Constitution Principle XV) — explicit `mvnw verify` tasks are included after each user-story implementation phase.
- No frontend tasks — feature is backend-only.
- No Flyway migration — feature introduces no schema changes.
- No new MapStruct mappers, no new DTOs (per data-model.md).
- The hook `.claude/hooks/check-code-review-checkpoint.sh` refuses a clean turn-end while any `[Review]` task is `[ ]` OR any `Findings:` block under a checked `[Review]` has open `[ ]` rows. Each finding row's resolution lives under the `[Review]` task itself — see T012/T017/T021 above for the per-review Findings sub-blocks.
