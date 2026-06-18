# Feature Specification: Throttle KNKV Backup-Referee Sync Fan-Out

**Feature Branch**: `149-throttle-knkv-backup-check`

**Created**: 2026-05-23

**Status**: Draft

**Input**: User description: "As a developer I want to throttle the check we do for the KNKV check for the backup referees. Right now a job per tenant gets created. I want to create a queue for these checks and make sure the checks are done spread over time. Use the Spring event support because we want to keep it simple."

## Background

The KNKV external-referee sync (features 146 and 147) currently runs as a scheduled fan-out: at each scheduled tick (Tuesday preview, Thursday post-cutoff) the system iterates through every tenant in a tight loop and, for each one, makes a synchronous call to the public KNKV API followed by an optional backup-promotion sweep. With the platform growing, this fan-out produces a burst of outbound requests to an external service we do not own and concentrates database/email work into a narrow window. The work itself is correct — we just want it spread out so the system stays a good citizen and remains predictable as the number of tenants grows.

## Clarifications

### Session 2026-05-23

- Q: What should the default throttle interval be between successive per-tenant KNKV syncs? → A: 60 seconds base interval, plus randomized jitter so successive runs don't hit KNKV on identical sub-second offsets. Throughput is not a concern — it is fine if a full run takes its time.
- Q: When a tenant's KNKV sync fails mid-run, what is the retry policy? → A: Re-enqueue the failed tenant once at the back of the queue (max 1 retry per tenant per run). The retry observes the same throttle interval. If the second attempt also fails, log and give up — next scheduled tick is the recovery.
- Q: Should the admin-triggered single-tenant sync endpoint flow through the throttled queue? → A: Add a parameter on the endpoint so the caller chooses: direct (synchronous, immediate result — default, matches today's behaviour) or queued (publishes the same event the scheduled tick uses, returns immediately, processed when the queue gets to it).

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Spread KNKV sync work over time (Priority: P1)

As a platform operator I want the scheduled KNKV external-referee sync to be enqueued per tenant and processed at a controlled pace, so that we do not send a burst of requests to KNKV's public API and we do not concentrate database/email work into a single short window.

**Why this priority**: This is the core of the feature. Without throttling, every additional tenant linearly increases the burst size and the risk of being rate-limited (or being perceived as abusive) by the KNKV public API. It also delays the work for tenants at the tail of the list while making earlier tenants block on a still-warm external service. Once this is in place the remaining stories are refinements.

**Independent Test**: Configure a test environment with multiple tenants that have a KNKV club id. Trigger the scheduled tick. Confirm via logs/metrics that per-tenant sync work is dispatched as discrete events and that the wall-clock spacing between successive KNKV API calls matches the configured throttle interval — instead of all calls landing inside the same second.

**Acceptance Scenarios**:

1. **Given** N tenants with a KNKV club id are configured **and** the scheduled tick fires, **When** the queue drains, **Then** each tenant's sync is processed exactly once and successive tenant syncs are separated by at least the configured throttle interval (default behaviour described in Assumptions).
2. **Given** a tenant's KNKV sync fails (HTTP error, parsing error, downstream exception), **When** the next tenant in the queue is due, **Then** that tenant is still processed and the failure is logged with the tenant id — one bad tenant does not abort the run.
3. **Given** the application is restarted in the middle of a run, **When** the next scheduled tick fires, **Then** the queue is rebuilt from the canonical list of tenants for that tick — no half-processed in-memory queue from the previous run is required to survive the restart.

---

### User Story 2 — Thursday promotion sweep follows the same throttling (Priority: P1)

As a platform operator I want the Thursday post-cutoff promotion sweep (which runs after each tenant's sync when auto-promotion is enabled) to flow through the same throttled queue, so that the email + database work it generates is also spread over time and the per-tenant ordering (sync → sweep → coordinator summary email) is preserved.

**Why this priority**: The Thursday tick is the heavier of the two — it can also trigger sweep work and send coordinator summary emails. If the throttle covered only the sync calls but not the follow-on sweep, the Thursday run would still produce an email burst.

**Independent Test**: With multiple tenants having `autoPromoteBackupRefereeEnabled = true` and pending unfilled games, trigger the Thursday tick. Verify that for each tenant the order sync → sweep → email is preserved and that successive tenants are spaced by the configured interval.

**Acceptance Scenarios**:

1. **Given** a tenant has `autoPromoteBackupRefereeEnabled = true` and the Thursday tick has fired, **When** that tenant's queued work is processed, **Then** the sync runs first, then the promotion sweep, then the coordinator summary email is sent — in that order, in a single logical unit of work for the tenant.
2. **Given** the Tuesday tick has fired, **When** any tenant's queued work is processed, **Then** only the sync runs and no promotion sweep is triggered — Tuesday remains a preview-only run.

---

### User Story 3 — Failures and skips are observable (Priority: P2)

As a platform operator I want clear log output indicating queue start, each tenant's outcome, and queue completion, so that I can confirm a run finished cleanly and diagnose which tenant failed without digging through partial logs.

**Why this priority**: We already have per-tenant logs; this story formalises the start/end markers and any throttle-related lines so the new behaviour is observable in production logs.

**Independent Test**: Trigger a tick and inspect logs. A start marker for the run, one log line per tenant with outcome, and an end marker with totals should be present.

**Acceptance Scenarios**:

1. **Given** a tick fires for N tenants, **When** the queue drains, **Then** the logs contain exactly one start marker, one outcome line per tenant, and one end marker with N processed, X failed.
2. **Given** a tenant has no KNKV club id configured, **When** the queue is built, **Then** that tenant is skipped silently (as today) and is not counted in the failure total.

---

### Edge Cases

- **Empty tenant list**: No tenants with a KNKV club id → run completes immediately with a single start/end log line and no outbound calls.
- **Application restart mid-run**: Any pending queued work is lost on shutdown — the next scheduled tick rebuilds the queue from scratch. We do not persist the queue and do not attempt to resume.
- **Overlapping ticks**: If a tick fires before the previous run has drained the queue (extreme tenant count or slow KNKV), the new tick re-enqueues each tenant once; duplicate work is acceptable rather than blocking the new tick. See Assumptions.
- **Backpressure on KNKV**: If a tenant's sync raises a transient KNKV error (timeout, 5xx), it is logged, the tenant is re-enqueued once at the back of the queue, and the next tenant proceeds. If the retry also fails the tenant is given up on for that run; the next scheduled tick will pick it up again.
- **Tenant added / removed mid-run**: A tenant added after the queue was built is not processed in the current run; a tenant removed after enqueue is still attempted (and will likely no-op or fail-soft when the club id is gone).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Tuesday and Thursday KNKV external-referee scheduled ticks MUST NOT process all tenants in a synchronous loop within the tick method.
- **FR-002**: Each tenant's per-tenant work MUST be dispatched as a discrete unit (one per tenant) onto a queue that processes items spread over time.
- **FR-003**: Successive per-tenant processing events MUST be separated by a configurable base interval (default: 60 seconds) plus a randomized jitter component, so that successive scheduled runs do not produce identical per-tenant timing offsets.
- **FR-004**: Per-tenant work MUST preserve the existing semantics: tenant context is set, sync runs, and on Thursday — only when `autoPromoteBackupRefereeEnabled` is true — the promotion sweep and coordinator summary email follow, in that order.
- **FR-005**: A failure (exception) processing one tenant MUST NOT prevent later queued tenants from being processed. The failed tenant MUST be re-enqueued at the back of the queue exactly once per run; on a second failure the tenant is given up on (logged and counted as failed in the run end marker).
- **FR-005a**: The retry MUST observe the same throttle interval as initial tenants — it does not bypass the spacing.
- **FR-006**: Tenants without a KNKV club id MUST continue to be skipped as they are today (not enqueued).
- **FR-007**: The throttle interval MUST be operator-configurable via existing configuration mechanisms (no code change needed to adjust it).
- **FR-008**: The system MUST log a run start marker, one per-tenant outcome line, and a run end marker with totals (processed, failed, skipped) for each tick.
- **FR-009**: The system MUST NOT persist the queue across application restarts — the next scheduled tick is the recovery mechanism.
- **FR-010**: The implementation MUST use Spring's built-in event publishing as the queue/dispatch mechanism rather than introducing a new external dependency (Quartz, JMS, Kafka, etc.). This is an explicit simplicity constraint from the requestor.
- **FR-011**: The existing admin-triggered single-tenant sync endpoint MUST accept a mode parameter that lets the caller choose between **direct** (synchronous; returns the sync result body) and **queued** (publishes the same per-tenant event the scheduled fan-out uses; returns an accepted/queued acknowledgement immediately). The default mode MUST be direct, preserving today's behaviour for existing callers.

### Key Entities *(include if feature involves data)*

- **TenantSyncRequest (event)**: Represents one tenant's pending KNKV check. Conceptually carries the tenant id and a flag indicating whether the promotion sweep should follow (Thursday only). It is a transient in-memory record, not stored.
- **Tenant**: Existing entity — the unit that owns one KNKV club id and one `autoPromoteBackupRefereeEnabled` flag.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: After this feature ships, the wall-clock time between successive outbound KNKV API calls during a scheduled run is at least the configured base interval (default 60s) and exhibits visible jitter from run to run (i.e., not always the same exact spacing) — measured from logs/metrics. The current burst of N calls within ~seconds is replaced with a paced, jittered sequence.
- **SC-002**: 100% of tenants with a KNKV club id are still processed exactly once per scheduled tick under normal operation.
- **SC-003**: A simulated failure for one tenant during a run leaves the remaining tenants processed — measured by introducing an exception in a test and confirming the rest of the queue still drains.
- **SC-004**: An operator can change the throttle interval without code changes or redeploys beyond restarting the service — verified by adjusting configuration and observing the new spacing on the next tick.
- **SC-005**: The Thursday run still produces, per tenant with auto-promotion enabled, exactly one coordinator summary email and zero duplicate sweep executions.

## Assumptions

- **Default throttle interval**: 60 seconds base with randomized jitter between tenants. Total run duration is explicitly *not* a constraint — it is acceptable for a Thursday run to take many minutes. Both the base interval and the jitter bound MUST be operator-configurable.
- **Tick cadence is unchanged**: The Tuesday and Thursday cron expressions remain as configured today; this feature changes how a tick processes tenants, not when it fires.
- **No new persistence**: The queue is in-memory only. The scheduled tick (twice a week) is itself the recovery mechanism — losing an in-flight queue on restart is acceptable.
- **No new external dependencies**: Spring's `ApplicationEventPublisher` + `@EventListener` (or equivalent built-in async event support) is the intended mechanism. Frameworks like Quartz, RabbitMQ, Kafka, or a database-backed work queue are explicitly out of scope.
- **One retry per tenant per run**: A failed tenant is re-enqueued once at the back of the queue (observing the same throttle). A second failure is given up on until the next scheduled tick.
- **Tuesday vs Thursday semantics unchanged**: Tuesday is preview-only (sync, no sweep). Thursday runs sweep + coordinator email when the tenant has opted in. This existing behaviour is preserved exactly.
- **Manual / on-demand sync**: The existing admin-triggered single-tenant sync endpoint stays synchronous by default but gains a parameter (e.g., `mode=direct|queued`) so callers can opt into the throttled queue when they want to test the queue path or batch background work; default behaviour is unchanged for existing callers.
- **Tenant list source is unchanged**: The canonical source for "which tenants to process" remains `organizationSettingsRepository.findAllClubIds()` — this spec does not change tenant discovery.
- **Observability scope is logs**: Adding a metrics/dashboard for queue depth or per-tenant timing is a nice-to-have but not required by this feature; logging changes called out in FR-008 are sufficient.
