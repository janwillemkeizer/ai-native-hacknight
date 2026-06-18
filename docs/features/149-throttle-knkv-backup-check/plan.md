# Implementation Plan: Throttle KNKV Backup-Referee Sync Fan-Out

**Branch**: `149-throttle-knkv-backup-check` (spec directory; current git branch is `main`)
**Date**: 2026-05-23
**Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `docs/features/149-throttle-knkv-backup-check/spec.md`

## Summary

The Tuesday and Thursday KNKV external-referee scheduled tick currently does a synchronous loop through every tenant inside `KnkvExternalRefereeSyncTask`, hitting the public KNKV API back-to-back and concentrating any follow-on promotion sweep + coordinator emails into the same narrow window. This feature replaces that in-process loop with **Spring application events**: the scheduled tick publishes one `KnkvTenantSyncRequestedEvent` per tenant onto an internal in-memory queue, and a single-threaded listener drains that queue with a configurable per-tenant base delay (default 60s) plus randomized jitter. Failed tenants are re-enqueued once at the back of the queue. The admin endpoint gains a `mode=direct|queued` parameter so callers can opt into the same throttled queue when testing it or backgrounding manual runs.

**Why this is simple**: We use Spring's built-in `ApplicationEventPublisher` + `@EventListener` (already used elsewhere in the codebase — see [Spring Application Events for Domain Events](../../../.specify/memory/research-library.md#spring-application-events-for-domain-events)) and the existing `TaskScheduler` from `SchedulingConfig`. No new dependencies. No persistence. No new threading constructs beyond what Spring already provides.

## Technical Context

**Language/Version**: Java 25 (backend only — no frontend changes)

**Primary Dependencies**: Spring Boot 4.0.6 (`ApplicationEventPublisher`, `@EventListener`, `TaskScheduler`, `@EnableScheduling` + `@EnableAsync` already configured in `SchedulingConfig`)

**Storage**: None — no schema changes, no new entities. The queue is in-memory.

**Testing**: JUnit 5 / Spring Boot Test for backend unit tests. No E2E (backend-only feature with no SPOF user journey per [Constitution Principle V](../../../.specify/memory/constitution.md)).

**Target Platform**: Spring Boot backend (`apps/backend`)

**Project Type**: Backend service (no UI surface)

**Performance Goals**:
- Per-tenant spacing ≥ configured base interval (default 60s) plus jitter
- Total Thursday-run wall-clock time is *not* a constraint — the spec explicitly accepts long runs

**Constraints**:
- MUST use Spring events (FR-010, explicit user constraint)
- MUST NOT introduce new external dependencies (Quartz/JMS/Kafka)
- MUST NOT add persistence — recovery is the next scheduled tick
- Queue draining MUST be single-threaded so the throttle interval is meaningful (parallel execution would defeat the throttle)
- Existing scheduled cron expressions and per-tenant semantics (Tuesday preview, Thursday sweep+email) MUST be preserved exactly

**Scale/Scope**:
- Tenant count today: single digits to low tens; design must remain fine up to ~100 tenants (100 × 60s = ~100 minutes — still safely inside the gap between Thursday tick and Saturday games)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Compliance | Notes |
|-----------|------------|-------|
| I. Simplicity First (KISS) | PASS | Uses framework-provided events + scheduler. No new abstractions, no new persistence, ~1 new component + 1 new event record. |
| II. Multi-Tenancy Isolation | PASS | Tenant context is set inside the listener exactly as it is today in `KnkvExternalRefereeSyncTask.syncSingleTenant`. No queries bypass `@TenantId`. |
| III. JPA Best Practices | PASS | No new JPA queries. Re-uses existing `OrganizationSettingsRepository.findAllClubIds()` and downstream services. |
| IV. Application Design System Consistency | N/A | No frontend changes. |
| V. Testing Discipline | PASS | Unit tests required (JUnit). No E2E SPOF — backend-only operational feature with no user-facing journey. |
| VI. Feature-Driven Development | PASS | Three prioritized user stories in spec (P1/P1/P2), each independently testable. |
| VII. Performance & Scale Awareness | PASS | Performance characteristics explicit: per-tenant spacing ≥ 60s, run duration unbounded by design. |
| VIII. Dutch Language | N/A | No user-facing strings. |
| IX. Framework Research | PASS | Research library already documents Spring events ([Spring Application Events for Domain Events](../../../.specify/memory/research-library.md#spring-application-events-for-domain-events)) and `@Async` virtual threads. See research.md for confirmation that no new context7 calls are needed. |
| X. Test Quality | PASS | 100% pass rate required as always; backend-only feature. |
| XI. Framework-First Development | PASS | Uses `ApplicationEventPublisher`, `@EventListener`, `TaskScheduler` — all Spring-provided. No custom queue/threading. |
| XII. Code Quality Discipline | PASS | `./mvnw verify` will be run; PMD already enforced. |
| XIII. Research Library Discipline | PASS | Existing entries cover the framework features used. Research.md cites them. |
| XIV. DevLogger | N/A | Backend feature. |
| XV. Backend Verification | PASS | `./mvnw verify` is mandatory after each backend task. |
| XVI. Backend Logic Discipline | PASS | Queue, scheduling, retry, jitter — all backend. |
| XVII. Explore Tool Discipline | PASS | Codebase exploration completed during `/speckit.specify` (existing `KnkvExternalRefereeSyncTask` analyzed) and during this plan (admin controller, scheduling config, properties). |

**Result**: All gates pass. No Complexity Tracking entries required.

**Post-Phase 1 re-check (2026-05-23)**: Phase 1 design did not introduce anything beyond what was scoped pre-research: one event record, one queue component, one config record, one modified endpoint, two modified files. All gates remain PASS — no new violations or justifications needed.

## Project Structure

### Documentation (this feature)

```text
docs/features/149-throttle-knkv-backup-check/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output (event record only — no DB entities)
├── quickstart.md        # Phase 1 output (verification recipe)
├── contracts/
│   └── admin-sync-endpoint.md  # Documents the mode parameter on the existing endpoint
└── tasks.md             # Phase 2 output (not produced by /speckit.plan)
```

### Source Code (repository root)

Backend-only feature. Changes are scoped to:

```text
apps/backend/src/main/
├── java/nl/janwillemkeizer/scheidsrechtersaanstellingen/
│   ├── config/
│   │   └── SchedulingConfig.java                       # MODIFY — expose a TaskScheduler bean if not already; add @Bean for throttle properties record (or via @ConfigurationProperties)
│   ├── services/
│   │   ├── KnkvExternalRefereeSyncTask.java            # MODIFY — stop calling syncSingleTenant() in a loop; publish one event per tenant instead. Keep cron annotations.
│   │   ├── KnkvTenantSyncQueue.java                    # NEW — single-threaded queue + scheduler-based drainer. Receives events, schedules next drain tick with base+jitter delay, invokes the sync.
│   │   └── KnkvTenantSyncRequestedEvent.java           # NEW — immutable record event: tenantId, withPromotionSweep, attempt (1 or 2 for retry tracking)
│   └── rest/
│       └── AdminExternalRefereeController.java         # MODIFY — add mode=direct|queued query param; queued mode publishes the event and returns 202 Accepted
└── resources/
    └── application.properties                          # MODIFY — add knkv.external-referee.fanout.base-delay-seconds=60 and knkv.external-referee.fanout.jitter-seconds=30

apps/backend/src/test/
└── java/nl/janwillemkeizer/scheidsrechtersaanstellingen/services/
    ├── KnkvTenantSyncQueueTest.java                    # NEW — unit test for the queue: ordering, throttle spacing, jitter bounds, retry semantics, empty queue, failure isolation
    └── KnkvExternalRefereeSyncTaskTest.java            # MODIFY — verify the scheduled tick now publishes N events (one per tenant) instead of invoking syncSingleTenant directly
```

**Structure Decision**: Single Spring Boot backend module. No new packages — the new queue component lives next to the existing `KnkvExternalRefereeSyncTask` in `services/` because they are the primary collaborators. The event record stays in the same package because it is an internal API not exposed outside the backend.

## Complexity Tracking

*Fill ONLY if Constitution Check has violations that must be justified.* None — all gates pass.

---

## App Workflow Planning Gates

### Codebase Exploration

- [x] Existing related implementation inspected — `apps/backend/src/main/java/.../services/KnkvExternalRefereeSyncTask.java` (the synchronous fan-out we're replacing), `KnkvExternalRefereeService.java` (per-tenant sync entry points incl. `syncForTenant`, `syncForTenantAsAdmin`), `BackupRefereePromotionService`, `BackupRefereePromotionEmailService`, `SchedulingConfig` (already enables `@EnableAsync` + `@EnableScheduling`)
- [x] Reusable services/components/patterns identified — Spring `ApplicationEventPublisher`, `TaskScheduler`, `@EventListener` (research library entry confirms pattern); `TenantContext.setTenantOverride()` already used by the existing task
- [x] Data model and integration points understood — No DB schema changes. Integration points: cron `@Scheduled` methods (`syncAllTenantsTuesday`, `syncAllTenantsThursday`), admin REST endpoint `POST /api/admin/external-referees/sync`
- [x] Files likely to change listed — see Project Structure above

### Research Library And Current Documentation

- [x] `.specify/memory/research-library.md` checked — entries for "Spring Application Events for Domain Events" (line 1659) and "@Async with Virtual Threads" (line 338) cover the framework features we need. Both have a stack-upgrade caveat ("re-verify under Spring Boot 4.0.6 / Hibernate 7.x") but `ApplicationEventPublisher` + `@EventListener` + `TaskScheduler` are core Spring Framework APIs whose behavior has not changed across 6.x → 6.2 → SB 4. No new context7 call needed.
- [x] Current framework/API documentation consulted where behavior may have changed — N/A; APIs used are stable.
- [x] New or updated research findings persisted — research.md documents the decision and the cited library entries (no new library entry warranted: nothing novel to record beyond what is already there).

### Call-Site Impact Analysis

| Affected Method/Surface | Call Site | Current Guarantee | Required Change | Task Coverage |
|-------------------------|-----------|-------------------|-----------------|---------------|
| `KnkvExternalRefereeSyncTask.runSyncFanOut(boolean)` | `syncAllTenantsTuesday()`, `syncAllTenantsThursday()` | Synchronous loop — every tenant processed before tick method returns | Replace loop body with `for (tenant) eventPublisher.publishEvent(new KnkvTenantSyncRequestedEvent(...))`. Tick method now returns immediately; queue drains in background. | T-fanout |
| `KnkvExternalRefereeSyncTask.syncSingleTenant(String, boolean)` | Loop inside `runSyncFanOut`; package-private for tests | Invoked synchronously in tick thread | No longer invoked from the tick. The same logic (sync → optional sweep → optional email) moves to the queue listener. Existing tests for this method are migrated to the listener. | T-fanout, T-queue |
| `AdminExternalRefereeController.sync(UUID, boolean)` | `POST /api/admin/external-referees/sync` | Always synchronous: returns the sync result body | Add `@RequestParam(name="mode", defaultValue="direct") String mode`. `direct` preserves today's behavior byte-for-byte. `queued` publishes the event, returns `202 Accepted` with `{ status: "queued", tenantId }` and *does not* execute the sweep inline. | T-admin-endpoint |
| `SchedulingConfig` | Spring bootstrap | `@EnableAsync` + `@EnableScheduling` configured; default `TaskScheduler` provided by Spring Boot | Expose / use Spring Boot's default `TaskScheduler` bean for queue drain delays. No new bean if the default suffices. | T-scheduling-config (no-op if default works) |
| `application.properties` | Bootstrap | Single existing `knkv.external-referee.throttle-seconds=60` is for per-tenant admin cooldown (unrelated to fan-out) | Add new properties `knkv.external-referee.fanout.base-delay-seconds=60` and `knkv.external-referee.fanout.jitter-seconds=30`. Existing `throttle-seconds` left unchanged. | T-properties |
| Test `KnkvExternalRefereeSyncTaskTest` | Existing unit test | Verifies synchronous loop calls `syncForTenant` per tenant | Replace expectations: verify N events are published (one per tenant) and that `syncForTenant` is NOT called from the tick thread. | T-fanout-test |

No other call sites reference these methods (verified by codebase exploration during `/speckit.specify`).

### UI Design-System Check

- [x] Coordinator frontend uses Angular CDK primitives, `@lucide/angular`, and SCSS design tokens — **N/A**, backend-only feature
- [x] No separate component library is introduced unless explicitly approved for this feature scope — **N/A**
- [x] User-facing text remains Dutch (`nl-NL`) — **N/A**, no user-facing strings
