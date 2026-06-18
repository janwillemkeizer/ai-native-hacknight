# Phase 0 Research: Throttle KNKV Backup-Referee Sync Fan-Out

**Date**: 2026-05-23
**Feature**: 149-throttle-knkv-backup-check

This file resolves all `NEEDS CLARIFICATION` markers from the Technical Context and documents the framework decisions backing the plan.

## Research Library Consultation

Per Constitution Principle XIII, the research library at `.specify/memory/research-library.md` was consulted first.

### Existing entries used

| Entry | Library location | How it's used here |
|-------|------------------|-------------------|
| Spring Application Events for Domain Events | line 1659 | Confirms the `ApplicationEventPublisher` + immutable event record + `@EventListener` pattern, including testing recipe and exception-isolation convention. |
| `@Async` with Virtual Threads | line 338 | Confirms that `@EnableAsync` is already in place on `SchedulingConfig` and that virtual threads back any async handlers when `spring.threads.virtual.enabled=true`. |

Both entries carry the stack-upgrade caveat `⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x`. The APIs we are using (`ApplicationEventPublisher`, `@EventListener`, `TaskScheduler`) are stable Spring Framework core APIs that have not changed materially across SB 3.5 → 4.0.6. **Decision: no new context7 call is needed.** Should the implementation surface unexpected behavior, that's the trigger to re-verify and update the library.

---

## Decisions

### D1. Event publishing mechanism — Spring `ApplicationEventPublisher`

- **Decision**: Use Spring's built-in `ApplicationEventPublisher` to publish one `KnkvTenantSyncRequestedEvent` per tenant from the scheduled tick. Handle them with a single `@EventListener`-annotated method on a new `KnkvTenantSyncQueue` component.
- **Rationale**: Explicit user constraint (FR-010). The pattern is already validated in this codebase (research-library entry, plus existing usage in org/club domain events). No new dependency. Zero migration cost if we ever want to swap in another transport later — the publisher/listener split keeps producers and consumers decoupled.
- **Alternatives considered**:
  - **Direct `BlockingQueue<>` + a single thread**: simpler to reason about, but reinvents what Spring already provides and bypasses Spring's event listener tooling (debugging, ordering, transactional listeners, testability).
  - **Quartz** or **Spring Batch**: massively over-engineered for "process at most one item per minute"; introduces persistent state we explicitly said we don't want.
  - **`@Async` listener with a custom executor**: would parallelize, defeating the throttle. We need *strict serialization*, not concurrency.

### D2. Throttle mechanism — `TaskScheduler.schedule(Runnable, Instant)` with self-rescheduling drain

- **Decision**: The queue holds a `Deque<KnkvTenantSyncRequestedEvent>` (single-producer-multiple-consumer not required — only the scheduled tick adds and only the drain thread consumes). The `@EventListener` enqueues. A single drainer scheduled via Spring's `TaskScheduler` pops one event, processes it (with retry-on-failure re-enqueue), and then re-schedules itself at `now + base + random(0, jitter)`. If the queue is empty on entry, the drainer stops and is restarted on the next `enqueue`.
- **Rationale**: This pattern produces *guaranteed* serialization (only one drain task in flight at any moment) and adapts naturally to the dynamic queue length. `TaskScheduler.schedule(...)` is a Spring-provided abstraction backed by the default `ThreadPoolTaskScheduler` Spring Boot configures automatically — no manual thread management.
- **Alternatives considered**:
  - **`@Scheduled(fixedDelay = 60_000L)` polling**: would always burn a thread tick even when the queue is empty, and the jitter would have to be encoded by adding `+ random` inside the method body; less clean and harder to test.
  - **`Thread.sleep` inside the listener**: blocks the listener thread for minutes per tenant, and worse, can block other unrelated events that share the listener's executor. Hard no.

### D3. Jitter strategy — uniform random delay `[base, base + jitterMax]`

- **Decision**: Compute next delay as `baseSeconds + ThreadLocalRandom.current().nextInt(0, jitterMaxSeconds + 1)`. Default `base = 60`, `jitterMax = 30`, giving 60–90s actual spacing per tenant.
- **Rationale**: The user explicitly asked for randomness so successive runs don't hit KNKV at identical sub-second offsets. A uniform jitter is the simplest and most defensible: easy to reason about, easy to test (lower-bound assertion), and matches the "exponential backoff" convention of bounded jitter from common networking patterns.
- **Alternatives considered**:
  - **Gaussian jitter**: nicer distribution but `ThreadLocalRandom` already gives uniform for free; testing is harder because of unbounded tails.
  - **Multiplicative jitter (`base * (1 ± 0.5)`)**: indistinguishable in practice for our magnitudes.

### D4. Failure handling — re-enqueue once at the back

- **Decision**: Each event carries an `attempt` field (default 1). On caught exception during processing, if `attempt == 1`, publish a new event with `attempt == 2` to re-enqueue. If `attempt == 2`, log and give up.
- **Rationale**: Clarification Q2 outcome. Putting the attempt counter on the event itself (rather than a side map keyed by tenant id) keeps state out-of-band of the queue and is naturally garbage-collected when the event is processed. Adheres to the "exception isolated in listener" convention from the research library.

### D5. Admin endpoint mode parameter — `mode=direct|queued`

- **Decision**: Add `@RequestParam(name="mode", defaultValue="direct") String mode` to `AdminExternalRefereeController.sync(...)`. `direct` returns today's response unchanged. `queued` publishes the event and returns `202 Accepted` with `{ "status": "queued", "tenantId": "...", "withPromotionSweep": ... }`.
- **Rationale**: Clarification Q3 outcome. The default preserves backwards compatibility (existing scripts/CI calls are unaffected) and the new behaviour is opt-in.

### D6. Configuration surface — namespaced under `knkv.external-referee.fanout.*`

- **Decision**: Two new properties: `knkv.external-referee.fanout.base-delay-seconds` (default 60) and `knkv.external-referee.fanout.jitter-seconds` (default 30). Bind via a `@ConfigurationProperties("knkv.external-referee.fanout")` record on `SchedulingConfig` or a dedicated `FanoutProperties` record.
- **Rationale**: Mirrors the existing `knkv.external-referee.*` namespace (cron expressions, throttle-seconds, timeouts). The existing `throttle-seconds=60` is for the admin per-tenant cooldown and stays unchanged — it has a different purpose than fan-out spacing.

### D7. Queue persistence — none

- **Decision**: In-memory only. On shutdown, any pending events are discarded.
- **Rationale**: The scheduled tick (Tue + Thu) is itself the recovery mechanism (Assumption in spec). Losing a queued tenant means it's picked up on the next Tue/Thu run — a maximum of ~48h of latency in the worst case, which is well within the operational tolerance for this batch job.

---

## NEEDS CLARIFICATION resolution

None remained in the Technical Context — all answered by the spec clarifications and decisions above.

## Source Code Inspection

Not required: feature does not touch Keycloak or TimeFold. Existing local source-tree inspection was limited to the project's own `apps/backend/src/main/java/.../services/` package, which is normal codebase exploration, not framework source inspection.

## Library updates

No new entries warranted — existing entries are sufficient. If the implementation surfaces noteworthy nuances (e.g., a Spring Boot 4 behavior change in `TaskScheduler` defaults), update the existing `Spring Application Events for Domain Events` entry with a `## Throttle/Queue patterns` subsection.
