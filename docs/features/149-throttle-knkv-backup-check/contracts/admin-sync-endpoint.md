# Contract: Admin External-Referee Sync Endpoint (extended)

**Feature**: 149-throttle-knkv-backup-check
**Endpoint**: `POST /api/admin/external-referees/sync`
**Existing controller**: `AdminExternalRefereeController.sync(...)` (introduced by features 146 and 147)
**Status**: Modified — adds an optional `mode` query parameter; default behaviour is unchanged.

## Request

| Parameter | Location | Type | Required | Default | Description |
|-----------|----------|------|----------|---------|-------------|
| `tenantId` | query | UUID | Yes | — | The tenant to sync. Must exist in `organization_settings`; otherwise 404. (Existing.) |
| `withPromotionSweep` | query | boolean | No | `false` | When `true`, the sync is followed by the backup-promotion sweep + coordinator summary email (existing behaviour from feature 147). |
| `mode` | query | enum `direct` \| `queued` | No | `direct` | **NEW.** `direct` executes the sync synchronously and returns the result body — byte-identical to today. `queued` publishes a `KnkvTenantSyncRequestedEvent` and returns immediately. |

## Responses

### `direct` mode (default — unchanged)

Same as today.

- `200 OK`: sync result body. If `withPromotionSweep=true`, body wraps the sync result alongside the sweep summary as it does today.
- `404 Not Found`: tenant is not in `organization_settings`.
- `409 Conflict`: a sync for this tenant is already in flight (existing `BUSY` outcome).
- `500`: unhandled error.

No regression. Existing clients that omit `mode` see exactly today's behaviour.

### `queued` mode (new)

- `202 Accepted` with body:

  ```json
  {
    "status": "queued",
    "tenantId": "5b8e1c2a-...-...",
    "withPromotionSweep": false,
    "queuePosition": 3
  }
  ```

  - `status`: always `"queued"` on success.
  - `tenantId`: the tenant id as accepted (string UUID).
  - `withPromotionSweep`: echoes the request parameter.
  - `queuePosition`: best-effort indication of position in the queue *after* the new event has been appended (1-based; `1` means it will be processed next). Best-effort because the queue may shift as the drain loop runs concurrently — useful for operators eyeballing the response, not load-bearing.

- `404 Not Found`: tenant is not in `organization_settings`. The request is **not** enqueued. (Same validation as direct mode, applied before publish.)
- `400 Bad Request`: unrecognized `mode` value (anything other than `direct` or `queued`, case-insensitive).

In `queued` mode the controller does **not** call `KnkvExternalRefereeService.syncForTenantAsAdmin(...)` or any sweep/email service. The actual work happens asynchronously in `KnkvTenantSyncQueue`'s drain loop.

## Side effects

- `direct` mode: identical to today (sync, optional sweep, optional email — all synchronous, all observable in the response body).
- `queued` mode: publishes exactly one `KnkvTenantSyncRequestedEvent(tenantId, withPromotionSweep, attempt=1)`. The event will be processed at most ~`baseDelay + jitter` seconds after the *current* drain task completes (or immediately, if the queue is idle). No response data conveys the eventual sync outcome — operators must inspect logs.

## Backwards compatibility

- Existing callers (CI scripts, manual `curl`, the admin UI if it exists) that omit `mode` are unaffected: they continue to receive the existing 200-OK sync-result body.
- The `withPromotionSweep` flag remains honored exactly as today in `direct` mode and is preserved on the published event in `queued` mode.

## Internal Event Contract

Although not exposed over HTTP, the event is part of the internal API contract:

```java
public record KnkvTenantSyncRequestedEvent(
    String tenantId,           // UUID string
    boolean withPromotionSweep,
    int attempt                // 1 on first publish, 2 on re-enqueue after failure
) {}
```

Published via `ApplicationEventPublisher.publishEvent(...)`. Handled by exactly one `@EventListener` method (`KnkvTenantSyncQueue.handleKnkvTenantSyncRequested(...)`).

Any other component MUST NOT add a second `@EventListener` for this event — the queue's invariants (serial processing, jittered spacing) depend on being the single consumer.
