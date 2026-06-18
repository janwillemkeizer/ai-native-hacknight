# Data Model: Throttle KNKV Backup-Referee Sync Fan-Out

**Feature**: 149-throttle-knkv-backup-check
**Date**: 2026-05-23

## Database Schema Changes

**None.** This feature introduces no entities, no columns, no migrations.

## In-Memory Domain Objects

The only new domain object is the event record that flows through the Spring `ApplicationEventPublisher`.

### `KnkvTenantSyncRequestedEvent` (immutable record)

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `tenantId` | `String` (UUID format) | Yes | The tenant whose KNKV external-referee sync should be performed. Matches the value the existing `TenantContext.setTenantOverride(...)` expects. |
| `withPromotionSweep` | `boolean` | Yes | `true` when the Thursday tick triggers it (sweep + coordinator email follow the sync, gated by the tenant's `autoPromoteBackupRefereeEnabled` flag). `false` for Tuesday previews and for direct admin calls. |
| `attempt` | `int` | Yes | `1` on initial publish; `2` after a re-enqueue. Used by the listener to enforce the "max 1 retry per run" rule (FR-005/FR-005a). |

**Lifecycle**:

1. **Published** by either:
    - `KnkvExternalRefereeSyncTask` during a scheduled tick — one event per tenant returned by `OrganizationSettingsRepository.findAllClubIds()` (tenants without a club id are still skipped at the source, never published).
    - `AdminExternalRefereeController.sync(...)` when `mode=queued`.
    - The queue listener itself when re-enqueueing a failed tenant (attempt 1 → attempt 2).
2. **Enqueued** by `KnkvTenantSyncQueue.@EventListener handleKnkvTenantSyncRequested(...)` onto an internal `Deque`.
3. **Processed** by the single-threaded drain loop:
    - Set tenant override
    - Run `KnkvExternalRefereeService.syncForTenant(...)`
    - If `withPromotionSweep == true` and `outcome != FAILED` and `autoPromoteBackupRefereeEnabled == true`: run `BackupRefereePromotionService.promoteBackupsForUpcomingSaturday()` and `BackupRefereePromotionEmailService.sendCoordinatorSummary(...)`
    - On exception during any of the above: if `attempt == 1`, publish a fresh event with `attempt = 2`; if `attempt == 2`, log and give up.
4. **Garbage-collected** when the drain method returns.

**No persistence.** The event lives only in JVM heap. A JVM restart loses the queue; the next scheduled tick is the recovery mechanism.

### `FanoutProperties` (configuration record)

| Field | Type | Default | Source property |
|-------|------|---------|-----------------|
| `baseDelaySeconds` | `long` | `60` | `knkv.external-referee.fanout.base-delay-seconds` |
| `jitterSeconds` | `int` | `30` | `knkv.external-referee.fanout.jitter-seconds` |

Bound via `@ConfigurationProperties("knkv.external-referee.fanout")`. Validated at startup: both fields must be `>= 0`; `jitterSeconds == 0` disables jitter (degenerate but legal — useful for tests).

## Relationships

There are no entity relationships to model. The event references a tenant by id (string UUID), but this is a transient reference, not a JPA association.

## Validation Rules

| Rule | Enforced where |
|------|----------------|
| `tenantId` is a valid UUID string | `KnkvTenantSyncQueue` parses it via `UUID.fromString(...)` inside the drain loop, mirroring the existing `KnkvExternalRefereeSyncTask.syncSingleTenant`. Invalid UUIDs are logged and skipped — same behavior as today. |
| `attempt` ∈ `{1, 2}` | Listener guards against any other value defensively, but the queue is the only producer of `attempt = 2` events, so this is a defense-in-depth check, not a runtime expectation. |
| `baseDelaySeconds >= 0` and `jitterSeconds >= 0` | `@ConfigurationProperties` validation at startup. |

## State Transitions

The event itself is immutable and has no state transitions. The queue has two implicit states:

- **Idle**: no drain task scheduled. Transitions to *Draining* on `@EventListener` invocation if the queue was empty.
- **Draining**: a drain task is scheduled on the `TaskScheduler`. Returns to *Idle* when the drain method observes an empty queue at entry.

## Out of Scope

- No new DTOs (the `202 Accepted` response from the queued admin endpoint can be a simple `Map<String, Object>` literal — consistent with the existing controller's body building).
- No new repository methods.
- No new MapStruct mappers.
