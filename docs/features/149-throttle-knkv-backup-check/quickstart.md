# Quickstart: Throttle KNKV Backup-Referee Sync Fan-Out

**Feature**: 149-throttle-knkv-backup-check
**Audience**: developer implementing or verifying this feature locally.

## Prerequisites

- Local backend running (`cd apps/backend && ./mvnw spring-boot:run`)
- PostgreSQL + Keycloak up (`docker-compose up -d`)
- At least 2 tenants in `organization_settings` with a non-blank `knkv_club_id` — clone production data with `/sync-tenant` if needed.
- (Optional) A second JVM-only tenant for failure-isolation testing — see "Simulating a failure" below.

## Configuration

Add the new properties to `apps/backend/src/main/resources/application.properties` (already covered by task `T-properties`):

```properties
knkv.external-referee.fanout.base-delay-seconds=60
knkv.external-referee.fanout.jitter-seconds=30
```

For local verification you'll want shorter values (the defaults make Thursday runs intentionally slow):

```properties
# LOCAL ONLY — shrink so you can watch a run drain in seconds
knkv.external-referee.fanout.base-delay-seconds=2
knkv.external-referee.fanout.jitter-seconds=1
```

## Verifying Story 1 — sync work is spread over time

1. Override `knkv.external-referee.cron-tuesday` to fire in the next minute (e.g., `0 */1 * ? * *`) or, easier, expose a private trigger and call it directly. Simplest: use the queued admin endpoint to enqueue several tenants in quick succession (see Story 3).
2. Tail the backend log:

   ```bash
   tail -f apps/backend/target/spring-boot.log | grep -E "KnkvTenantSyncQueue|KnkvExternalRefereeSyncTask"
   ```

3. Expected log shape (with local 2s/1s values):

   ```text
   KnkvExternalRefereeSyncTask  - KNKV external-referee fan-out tick (TUE preview) — publishing 3 events
   KnkvTenantSyncQueue           - Queue draining: 3 pending, attempt=1 tenantId=<uuid-A>
   KnkvTenantSyncQueue           - Sync done tenantId=<uuid-A> outcome=UPDATED elapsed=412ms
   KnkvTenantSyncQueue           - Queue draining: 2 pending, attempt=1 tenantId=<uuid-B>
   ...
   KnkvTenantSyncQueue           - Queue drained (3 processed, 0 failed)
   ```

4. Spacing assertion: the timestamps between successive "Queue draining" lines MUST be `>= baseDelaySeconds`. Eye-check or:

   ```bash
   grep "Queue draining" spring-boot.log | awk '{print $1, $2}' | uniq
   ```

## Verifying Story 2 — Thursday sweep follows the same throttling

1. Set one tenant's `auto_promote_backup_referee_enabled = TRUE`:

   ```bash
   PGPASSWORD=<password> psql -h localhost -p 5432 -U scheidsrechters -d scheidsrechtersaanstellingen \
     -c "UPDATE organization_settings SET auto_promote_backup_referee_enabled = TRUE WHERE tenant_id = '<uuid-A>';"
   ```

2. Trigger the Thursday fan-out (override the THU cron similar to Tuesday, or use the admin endpoint with `withPromotionSweep=true&mode=queued`).
3. Expected log order for the opted-in tenant:

   ```text
   Sync done tenantId=<uuid-A> outcome=UPDATED
   PromotionSweep run for tenantId=<uuid-A>: promoted=N, ...
   Coordinator summary email queued for tenantId=<uuid-A>
   ```

4. For non-opted-in tenants, only the "Sync done" line should appear — no sweep, no email.

## Verifying Story 3 — failure observability + retry semantics

### Triggering the queued admin endpoint

```bash
TOKEN=$(...) # obtain via the API Token Retrieval recipe in CLAUDE.md

# Direct (default — unchanged):
curl -i -X POST "http://localhost:8081/api/admin/external-referees/sync?tenantId=<uuid-A>" \
  -H "Authorization: Bearer ${TOKEN}"

# Queued:
curl -i -X POST "http://localhost:8081/api/admin/external-referees/sync?tenantId=<uuid-A>&mode=queued" \
  -H "Authorization: Bearer ${TOKEN}"
# Expect HTTP/1.1 202 Accepted
# Body: {"status":"queued","tenantId":"<uuid-A>","withPromotionSweep":false,"queuePosition":1}
```

### Simulating a failure for retry verification

In the unit tests (preferred), inject a mocked `KnkvExternalRefereeService` that throws once for a specific tenant, then succeeds. Assert:

- The drain loop catches the exception and publishes a fresh event with `attempt = 2`.
- The retry observes the configured throttle (no immediate retry burst).
- A second failure for the same tenant is logged and **not** re-enqueued a third time.

Locally without code mocking: temporarily set `knkv.external-referee.program-url` to an unreachable URL for one round, then restore — the run will show one tenant failing, retrying once, then giving up; the rest of the queue continues unaffected.

## Verifying log markers (FR-008)

```bash
grep -E "KnkvTenantSyncQueue.*Queue (draining|drained)|publishing [0-9]+ events" spring-boot.log
```

Expected exactly:

- One `publishing N events` line per scheduled tick (or `publishing 1 event` when queued via the admin endpoint).
- One `Queue draining` line per processed event.
- One `Queue drained (N processed, M failed)` line per run when the queue empties.

## Running tests

```bash
cd apps/backend
./mvnw test -Dtest='KnkvTenantSyncQueueTest,KnkvExternalRefereeSyncTaskTest'
```

Full backend verification (mandatory per Constitution Principle XV):

```bash
cd apps/backend
./mvnw verify
```

Expect `BUILD SUCCESS` with zero PMD violations.

## Rollback

If anything goes sideways in production:

1. Revert the commit on `main`. The previous synchronous behaviour returns immediately on the next scheduled tick.
2. No database changes to roll back. No persisted queue state to drain.
3. The admin endpoint reverts to its pre-mode-parameter contract; existing callers omitting `mode` are unaffected throughout.
