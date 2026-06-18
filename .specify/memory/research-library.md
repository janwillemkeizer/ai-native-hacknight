# Research Library

This file contains research findings from feature implementation. Consult this library before conducting new research
(Constitution Principle XIII).

**Last Updated**: 2026-03-29

---

## Google APIs

### Google Sheets API v4 + OAuth2 (Java)

**Date Added**: 2026-03-29
**Component Version**: google-api-client 2.7.2, google-api-services-sheets v4-rev20241203-2.0.0, google-api-services-drive v3-rev20241206-2.0.0
**Researched By**: specs/131-google-sheets-export

**Summary**: Server-side Google Sheets integration using OAuth2 authorization code flow with refresh tokens. Creates/updates spreadsheets and sets sharing permissions via Drive API.

**Key Findings**:
- `GoogleAuthorizationCodeFlow` with `setAccessType("offline")` to obtain refresh tokens
- `GoogleCredential` auto-refreshes expired access tokens using stored refresh token
- Authorization code flow for web apps: redirect to Google consent → callback with code → exchange for tokens
- `state` parameter in OAuth flow must be signed to prevent CSRF
- Required scopes: `https://www.googleapis.com/auth/spreadsheets` + `https://www.googleapis.com/auth/drive.file`
- `drive.file` scope only grants access to files created by the app (minimal permission)
- `spreadsheets.values.update` (PUT) for writing data to a range, `valueInputOption: USER_ENTERED` for auto-formatting
- `spreadsheets.create` returns spreadsheet ID, used for subsequent updates
- Drive API `permissions.create` with `type: "anyone", role: "reader"` for public sharing
- Refresh tokens can be revoked by user in Google Account settings — handle gracefully

**Source URLs**:
- https://github.com/googleapis/google-api-java-client/wiki/OAuth2
- https://developers.google.com/workspace/sheets/api/reference/rest/v4

**Applicability**: Any Java backend needing to create/update Google Sheets on behalf of users

---

## DevOps / Deployment

### Docker Compose Zero-Downtime Rolling Updates

**Date Added**: 2026-03-24
**Component Version**: Docker Compose 3.8, Nginx Alpine
**Researched By**: specs/130-zero-downtime-deployment

**Summary**: Zero-downtime deployments on a single VPS with Docker Compose can be achieved using a scale-up/health-check/nginx-reload/scale-down pattern without additional tools like Kubernetes or Docker Swarm.

**Key Findings**:
- `docker compose up -d --no-deps --scale <service>=2 <service>` starts a new container alongside the old one
- Docker's internal DNS automatically resolves service names to all running container IPs
- `nginx -s reload` is inherently zero-downtime: old workers finish in-flight requests while new workers use updated upstreams
- Services MUST NOT use `container_name` or host port bindings to allow scaling
- docker-rollout (github.com/wowu/docker-rollout) exists as a CLI plugin but adds a dependency

**Source URLs**:
- https://www.tines.com/blog/simple-zero-downtime-deploys-with-nginx-and-docker-compose/
- https://github.com/wowu/docker-rollout

**Applicability**: Any Docker Compose + Nginx deployment on a single server needing zero-downtime updates

---

### Flyway Backward-Compatible Migrations (Expand-Contract Pattern)

**Date Added**: 2026-03-24
**Component Version**: Flyway (Spring Boot 3.5), PostgreSQL 15

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/130-zero-downtime-deployment

**Summary**: The expand-contract pattern enables backward-compatible schema changes across multiple deployments, ensuring the running application version continues to work while migrations execute.

**Key Findings**:
- Safe single-deployment operations: ADD nullable column, ADD table, ADD index, INSERT data
- Column rename requires 3 deployments: (1) add new + write both, (2) migrate + read new, (3) drop old
- Column removal requires 2 deployments: (1) stop using column in code, (2) drop column
- New columns MUST be nullable during transition (old code inserts NULL)
- Never rollback database migrations; only rollback application versions

**Source URLs**:
- https://github.com/spring-attic/zero-downtime-deployment/blob/main/zero-downtime.adoc
- https://spring.io/blog/2016/05/31/zero-downtime-deployment-with-a-database/

**Applicability**: Any feature with Flyway migrations deployed using zero-downtime strategy

---

## Angular

### PWA / Service Worker (`@angular/service-worker`)

**Date Added**: 2026-03-11
**Component Version**: @angular/service-worker 21.x, Angular 21.1.6
**Researched By**: specs/107-referee-portal-pwa

**Summary**: Angular provides built-in PWA support via the `@angular/pwa` schematic and `@angular/service-worker` package. The schematic automates manifest creation, icon generation, service worker registration, and index.html updates.

**Key Findings**:
- `ng add @angular/pwa` bootstraps all PWA files: manifest, icons, ngsw-config.json, provideServiceWorker()
- `ngsw-config.json` defines `assetGroups` (app shell caching) and `dataGroups` (API caching)
- `navigationUrls` array with negative patterns (`!/**/realms/**`) excludes routes from SW interception
- `navigationRequestStrategy: "freshness"` ensures navigation requests go to network first (critical for auth redirects)
- `SwUpdate.versionUpdates` observable emits `VERSION_READY` when new app version is downloaded
- Service worker only works over HTTPS or localhost — production requirement already met
- No `dataGroups` needed if API calls should not be cached

**Configuration Pattern**:
```json
{
  "navigationUrls": ["/**", "!/**/*.*", "!/**/*__*", "!/**/realms/**"],
  "navigationRequestStrategy": "freshness",
  "assetGroups": [
    { "name": "app", "installMode": "prefetch", "resources": { "files": ["/index.html", "/manifest.webmanifest"] } },
    { "name": "assets", "installMode": "lazy", "resources": { "files": ["/assets/**", "/*.(svg|png|jpg|woff2)"] } }
  ]
}
```

**Source URLs**:
- [Angular Service Worker Getting Started](https://angular.dev/ecosystem/service-workers/getting-started)
- [Angular Service Worker Config](https://angular.dev/ecosystem/service-workers/config)
- context7 library ID: /websites/angular_dev

**Applicability**: Any Angular app that needs PWA support (installability, app shell caching, update notifications)

---

### Keycloak-Angular HasRoles Directive (*kaHasRoles)

**Date Added**: 2026-01-01
**Component Version**: keycloak-angular 26.2.x, Angular 20.x
**Researched By**: specs/084-admin-routes

**Summary**: keycloak-angular provides the `*kaHasRoles` structural directive for conditionally rendering UI elements based on user roles. Supports both realm roles and resource (client) roles.

**Key Findings**:
- Use `*kaHasRoles="['role1', 'role2']; kaHasRolesCheckRealm: true"` for realm role checks
- User needs at least ONE of the specified roles (OR logic)
- Element is completely removed from DOM if user lacks roles (not just hidden)
- Import `HasRolesDirective` from `keycloak-angular` in component imports
- For resource roles: use `kaHasRolesResource: 'client-id'` without `kaHasRolesCheckRealm`

**Input Properties**:
| Input | Type | Description |
|-------|------|-------------|
| `kaHasRoles` | `string[]` | Array of roles to check |
| `kaHasRolesResource` | `string` | Optional client ID for resource role check |
| `kaHasRolesCheckRealm` | `boolean` | Check realm roles (default: false) |

**Code Example**:
```html
<!-- Realm role check -->
<button type="button" *kaHasRoles="['admin']; kaHasRolesCheckRealm: true">
  Admin Only
</button>

<!-- Resource role check -->
<div *kaHasRoles="['read', 'write']; kaHasRolesResource: 'my-client'">
  Client Role Content
</div>

<!-- Combined realm + resource -->
<div *kaHasRoles="['admin']; kaHasRolesResource: 'my-client'; kaHasRolesCheckRealm: true">
  Admin in realm OR has role in my-client
</div>
```

**Source URLs**:
- [keycloak-angular Directives Documentation](https://github.com/mauriciovigolo/keycloak-angular/blob/main/docs/directives.md)

**Applicability**: Any UI element that should only be visible to users with specific roles (navigation links, admin sections, feature toggles)

---

### Token Auto-Refresh (keycloak-angular)

**Date Added**: 2025-12-05
**Component Version**: keycloak-angular 26.2.1, Angular 20.0.0
**Researched By**: specs/003-token-refresh

**Summary**: keycloak-angular provides built-in `withAutoRefreshToken` feature that handles token refresh automatically
based on user activity. No custom implementation needed.

**Key Findings**:
- Use `withAutoRefreshToken({ sessionTimeout: 3600000, onInactivityTimeout: 'logout' })` in app config
- Session timeout is in milliseconds (3600000 = 60 minutes)
- Automatically refreshes tokens based on user activity (mouse, keyboard, touch events)
- `onInactivityTimeout: 'logout'` logs user out after inactivity period

**Source URLs**:
- Official keycloak-angular documentation
- Project implementation in `frontend/src/app/app.config.ts`

**Applicability**: Any feature requiring Keycloak token management or session handling

---

### JWT Expiration Monitoring

**Date Added**: 2025-12-05
**Component Version**: Angular 20.0.0, keycloak-angular 26.2.1
**Researched By**: specs/004-logout-notification

**Summary**: Monitor JWT `exp` claim directly instead of client-side timers to prevent drift. Use `KEYCLOAK_EVENT_SIGNAL`
to detect token refresh events.

**Key Findings**:
- JWT `exp` claim contains server-issued expiration timestamp (seconds since epoch)
- Use `interval()` from RxJS to periodically check remaining time
- `KEYCLOAK_EVENT_SIGNAL` emits `OnAuthRefreshSuccess` when token is refreshed
- Page Visibility API (`document.visibilityState`) prevents dialogs in background tabs
- Show warning 2 minutes before expiration for user action

**Source URLs**:
- Keycloak-angular event handling documentation

**Applicability**: Session expiration warnings, logout notifications, token-based timing features

---

### Toggle Button + Clear Control Accessibility Pattern

**Date Added**: 2026-05-14
**Component Version**: Angular 21, native HTML buttons, WAI-ARIA APG
**Researched By**: specs/145-filter-by-status

**Summary**: Inline filter chip with a toggle body and a separate × clear control, both keyboard-accessible. Use two sibling `<button>` elements wrapped in a non-interactive `<span>` — never nest `<button>` inside `<button>` (invalid HTML).

**Key Findings**:
- Chip body: `<button type="button" [attr.aria-pressed]="isActive" [attr.aria-label]="bodyAriaLabel" (click)="onToggle()">`. Use `aria-pressed` to communicate toggle state; label varies by state ("N items — filter toepassen" inactive, "Filter actief: N items" active).
- Clear control: separate sibling `<button type="button" aria-label="Filter wissen" (click)="onClear()">`, rendered only when active. Hit area at least 20×20 with 12×12 icon.
- Body click is a no-op when already active — clearing must happen via the explicit × so the affordance is unambiguous (mirrors design language of GitHub/Linear filter chips).
- Wrapper `<span>` provides the visual pill shell without becoming a third focus target. No event propagation glue needed because the buttons are siblings, not nested.
- Visual signalling beyond colour: shape change (filled pill vs plain text) AND × icon presence are redundant cues so the pattern works without colour (WCAG 1.4.1).
- Focus management: native button semantics provide Tab/Enter/Space; add `:focus-visible` outline to make focus ring visible.

**Code Example**:
```html
<span class="status-chip"
      [class.status-chip--active]="isActive">
  <button type="button" class="status-chip__body"
          [attr.aria-pressed]="isActive"
          [attr.aria-label]="bodyAriaLabel"
          (click)="onToggle()">
    <b>{{ count }}</b>open
  </button>
  @if (isActive) {
    <button type="button" class="status-chip__clear"
            aria-label="Filter wissen"
            (click)="onClear()">
      <svg lucideX></svg>
    </button>
  }
</span>
```

**Source URLs**:
- WAI-ARIA Authoring Practices — Toggle Button pattern (https://www.w3.org/WAI/ARIA/apg/patterns/button/)
- HTML spec — Interactive content (nesting rules forbid `<button>` in `<button>`)

**Applicability**: Any inline filter chip, tag, or removable-pill UI where the body toggles a filter and a separate × clears it. Reusable for status filters, tag pickers, search chips.

---

### Deriving a Filtered Step/Item List with `computed()`

**Date Added**: 2026-06-13
**Component Version**: Angular 21
**Researched By**: docs/features/185-select-wizard-imports

**Summary**: A multi-step wizard (or any list whose visible items depend on user
choice) can derive its active item list with a `computed()` over a `signal<Set<Key>>`
selection. Every downstream derivation (current item, "step X of Y", progress rail)
that already reads the list via `computed()` then updates reactively for free — no
parallel "is this index visible" bookkeeping.

**Key Findings**:
- Replace a hardcoded `readonly steps = [...]` with
  `steps = computed(() => [first, ...ORDER.filter(c => selection().has(c.key)), last])`.
  Template `@for (s of steps(); track s.key)` and `@switch (currentKey())` then need
  no other change.
- Guard index reads against a transiently-shorter array:
  `steps()[stepIndex()]?.key ?? <fallback>`. Safe-by-construction if selection is only
  editable while `stepIndex === 0`, but the `?.` is a cheap backstop.
- A `signal<Set<Key>>` reset on each component instantiation gives per-open default
  state with zero persistence code (one CDK `dialog.open()` = one fresh instance).
- Side effects tied to "leaving step N" (e.g. a fire-and-forget pre-flight call) must
  move to a stable anchor (the confirm handler) when steps can be filtered out —
  otherwise the trigger silently never fires for subsets that exclude that step.

**Source URLs**:
- context7 `/websites/angular_dev` — https://angular.dev/guide/signals,
  https://angular.dev/tutorials/signals/2-deriving-state-with-computed-signals
- In-repo: `apps/frontend/src/app/onboarding/onboarding-wizard/onboarding-wizard.component.ts`

**Applicability**: Any Angular signal-driven wizard, stepper, or conditional list
where the visible set is a user-chosen subset of a fixed ordered set.

---

## Hibernate

### Instant / TIMESTAMP WITH TIME ZONE Mapping

**Date Added**: 2026-03-15
**Component Version**: Hibernate 6.x (Spring Boot 3.5)

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/115-consistent-timezones
**Sources**: context7 `/hibernate/hibernate-orm` Entities.adoc, basic_types.adoc

**Summary**: By default, `java.time.Instant` maps to plain `TIMESTAMP` in Hibernate. To map Instant to `TIMESTAMP WITH TIME ZONE`, use either per-field `@JdbcTypeCode(SqlTypes.TIMESTAMP_WITH_TIMEZONE)` or the global property `hibernate.type.preferred_instant_jdbc_type=TIMESTAMP_WITH_TIMEZONE`.

**Key Findings**:
- `hibernate.type.preferred_instant_jdbc_type=TIMESTAMP_WITH_TIMEZONE` — global config, no per-field annotations needed
- `hibernate.jdbc.time_zone=UTC` — ensures JDBC driver normalizes all temporal operations to UTC
- `@CreationTimestamp` and `@UpdateTimestamp` natively support `Instant` in Hibernate 6.x
- In Spring Boot: set via `spring.jpa.properties.hibernate.type.preferred_instant_jdbc_type=TIMESTAMP_WITH_TIMEZONE`
- JavaTimeModule (Jackson) serializes Instant as ISO 8601 with Z suffix when `WRITE_DATES_AS_TIMESTAMPS` is disabled — no custom serializer needed
- PostgreSQL migration: `ALTER COLUMN col TYPE TIMESTAMP WITH TIME ZONE USING col AT TIME ZONE 'UTC'`

### TimeFold Solver and Instant Fields

**Date Added**: 2026-03-15
**Component Version**: TimeFold Solver (local repo inspection)
**Researched By**: specs/115-consistent-timezones
**Sources**: Local timefold-solver repo — DeepCloningUtils.java, TemporalValueRange.java, design-patterns.adoc

**Summary**: Instant is registered as an immutable type in TimeFold and is safe for entity fields. However, TimeFold docs recommend LocalDateTime for single-timezone models and OffsetDateTime for multi-timezone. This recommendation applies to planning VARIABLES, not regular entity fields.

**Key Findings**:
- Instant is in `IMMUTABLE_CLASSES` set — never deep-cloned during solution cloning
- No dedicated `createInstantValueRange()` in ValueRangeFactory — generic `createTemporalValueRange()` works
- For fields that are NOT planning variables (like Game.startTime/endTime where referee is the planning variable), Instant works without issues
- `Instant.isBefore()` / `isAfter()` provide the same comparison API as LocalDateTime

---

## Spring Boot

### KNKV Public Program API (api-mijn.korfbal.nl)

**Date Added**: 2026-05-15
**Component Version**: Spring Boot 4.0.6, Spring Framework 7.0, Java 25, Hibernate 7.x

**Researched By**: specs/146-knkv-external-referee

**Summary**: KNKV publishes an undocumented public JSON endpoint
`GET https://api-mijn.korfbal.nl/api/v2/clubs/{clubRefId}/program?dateFrom=YYYY-MM-DD&dateTo=YYYY-MM-DD`
that returns weekly match data with assigned officials. Treat as a good-neighbour external API: no auth, no SLA, no formal contract. Honour ETags via `If-None-Match` for 304 responses (~300 bytes vs. ~1.4 kB body for a one-week window of an active club).

**Key Findings**:
- **Browser-style User-Agent required**: empty/missing UA → blocked. Use the same constant as `KnkvTeamFetchService.USER_AGENT`.
- **`dateFrom`/`dateTo` query params dramatically shrink the body**: ~1.4 kB for a one-week window vs. up to ~45 kB unfiltered. Reverse-engineered from `mijn.korfbal.nl` via DevTools.
- **ETag support**: weak ETags (`W/"…"` form) emitted on every 200; `If-None-Match` returns 304 with empty body. Stable across days when the program is unchanged.
- **`Accept-Encoding: gzip` is silently ignored** (no `content-encoding` echoed) — cheap to include for future-proofing.
- **`FAIL_ON_UNKNOWN_PROPERTIES = false`** required on `ObjectMapper` — KNKV adds undocumented fields without notice.
- **Officials list shape**: `match.official[]` may be empty, contain a `roleDescription` of `"Scheidsrechter"`, `"Bondscoach"`, etc. Primary referee = first `Scheidsrechter`, else first entry.
- **Placeholder names round-trip verbatim**: e.g. `firstname=""`, `name="Verenigingsscheidsrechter"`.
- **Cadence**: KNKV publishes weekly — Tuesday for the coming Saturday, confirmed by Friday. Scheduled syncs every Tuesday + Friday at 06:30 Europe/Amsterdam (cron `0 30 6 ? * TUE,FRI`).
- **Spring Boot 4 HTTP client API**: `org.springframework.boot.http.client.ClientHttpRequestFactoryBuilder.detect().build(HttpClientSettings.defaults().withConnectTimeout(...).withReadTimeout(...))` (replaces the 3.5 `ClientHttpRequestFactories` + `ClientHttpRequestFactorySettings`).
- **`UriComponentsBuilder.fromUriString(template).buildAndExpand(Map.of("clubRefId", clubId))`** for URLs that use `{name}` placeholder syntax (not `%s`).

**Source URLs**:
- Live probe via `curl` against `https://api-mijn.korfbal.nl/api/v2/clubs/NCX19G2/program`
- DevTools recording of `mijn.korfbal.nl` (reverse-engineered query params)

**Applicability**: Any feature consuming the KNKV public program endpoint. Reusable for future enrichment of game data (officials, status, dates) when KNKV exposes additional fields.

---

### @Async with Virtual Threads

**Date Added**: 2026-03-20
**Component Version**: Spring Boot 3.5.11, Spring Framework 6.2, Java 25

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/125-async-login-link

**Summary**: Spring's `@Async` annotation on void methods provides fire-and-forget async execution. Requires `@EnableAsync` on a `@Configuration` class. With `spring.threads.virtual.enabled=true`, Spring Boot auto-configures `SimpleAsyncTaskExecutor` using virtual threads -- no custom thread pool needed.

**Key Findings**:
- `@Async` uses proxy-based AOP: self-invocation (calling `@Async` method from same class) bypasses proxy and runs synchronously
- Void `@Async` methods: exceptions are uncaught by default, logged only. Use `AsyncUncaughtExceptionHandler` or try-catch inside the method
- `@EnableAsync` must be on a `@Configuration` class (can coexist with `@EnableScheduling`)
- Virtual threads: when `spring.threads.virtual.enabled=true`, `SimpleAsyncTaskExecutor` uses virtual threads automatically
- No custom `TaskExecutor` bean needed when virtual threads are enabled

**Source URLs**:
- https://docs.spring.io/spring-framework/reference/6.2/integration/scheduling (context7: `/websites/spring_io_spring-framework_reference_6_2`)
- https://docs.spring.io/spring-boot/3.5/-SNAPSHOT/reference/features/task-execution-and-scheduling (context7: `/websites/spring_io_spring-boot_3_5`)

**Applicability**: Any Spring Boot feature needing fire-and-forget background processing (email sending, notification dispatch, etc.)

---

### Hibernate @TenantId Filtering

**Date Added**: 2025-12-05
**Component Version**: Hibernate 6.x, Spring Boot 3.4.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: Multiple features (core architecture)

**Summary**: `@TenantId` annotation provides automatic tenant filtering for JPQL queries but NOT for native SQL queries.

**Key Findings**:
- `@TenantId` on entity field enables automatic DISCRIMINATOR-based filtering
- Native SQL queries bypass `@TenantId` - manually add tenant conditions
- `@OneToMany` associations may bypass filtering in complex queries - verify
- Bulk update/delete operations may not respect filtering
- Use JPQL instead of native SQL when possible

**Source URLs**:
- Hibernate Multi-tenancy documentation
- Vlad Mihalcea blog posts

**Applicability**: Any feature touching domain entities, especially queries and batch operations

---

### JPA Entity Lifecycle Best Practices

**Date Added**: 2025-12-05
**Component Version**: Hibernate 6.x, Spring Boot 3.4.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: Multiple features (core architecture)

**Summary**: Use synchronization helper methods for bidirectional relationships, fetch managed instances for transient
references, avoid redundant save() calls on managed entities.

**Key Findings**:
- Use `addRelation()`, `removeRelation()` helper methods to maintain bidirectional integrity
- Replace transient entity references (from JSON) with managed instances via `findById()`
- Dirty checking handles updates automatically - no explicit `save()` needed for managed entities
- Use remove-update-add merge strategy for collections (never clear-and-add)
- `@Transactional` batches operations to minimize flushes

**Source URLs**:
- Vlad Mihalcea blog: "Merge Entity Collections JPA Hibernate"
- Hibernate Spring Boot Best Practices GitHub repo

**Applicability**: Any service layer code persisting or updating entities

---

### @DynamicUpdate — Preventing Read-Modify-Write Column Clobber

**Date Added**: 2026-05-23
**Component Version**: Hibernate 7.x (`@DynamicUpdate` is stable since 5.x), Spring Boot 4.0.6
**Researched By**: docs/features/149-throttle-knkv-backup-check (found during live quickstart verification)

**Summary**: Without `@org.hibernate.annotations.DynamicUpdate`, Hibernate emits UPDATE statements containing **every mapped column** of an entity. When a service does a read-modify-write on a multi-column entity (load → change one field → save), the UPDATE rewrites all columns with the entity's stale load-time snapshot — silently clobbering any concurrent out-of-band write to OTHER columns (psql ops fix, sibling-service targeted UPDATE, cache-evict race, migration script). Adding `@DynamicUpdate` makes Hibernate emit UPDATEs containing only the columns whose in-memory values actually changed since load.

**Key Findings**:
- The default UPDATE generator pre-compiles a static SQL string with every column → no per-call overhead, but every save rewrites every column.
- The dirty-check Hibernate uses for "changed?" compares the entity's CURRENT value against the SNAPSHOT taken at load time. A column the caller never touched is still in the UPDATE without `@DynamicUpdate`.
- The bug only manifests when the in-memory snapshot is stale relative to the DB. Common triggers:
  - A `@Cacheable` repository read returns an entity from cache while another writer has since updated the DB.
  - An ops engineer runs a manual `psql` UPDATE between scheduled writes.
  - A sibling service uses a targeted JDBC UPDATE instead of going through JPA.
- `@DynamicUpdate` has a small per-call cost (Hibernate composes the SQL string on each save instead of reusing a prepared one). Negligible for low-frequency-write entities; consider profiling for high-frequency ones.
- `@DynamicUpdate` does NOT fix cache staleness on READS — it only protects WRITES from clobbering other columns. If a service decides logic based on a cached-and-stale entity, the bug is in the cache layer, not here.
- Pairs naturally with `@OptimisticLocking(type = OptimisticLockType.DIRTY)` for full concurrent-modification safety, but that requires a `@Version` column or per-field dirty tracking — heavier and not always needed.
- `@DynamicInsert` exists for the same reason on INSERT statements; rarely needed because INSERTs usually involve setting all not-null columns anyway.

**Code Example**:
```java
@Entity
@DynamicUpdate                           // ← add this annotation
@Table(name = "organization_settings", ...)
public class OrganizationSettings extends AbstractBaseEntity {
  @Column(name = "knkv_program_synced_at") private Instant knkvProgramSyncedAt;
  @Column(name = "auto_promote_backup_referee_enabled", nullable = false)
  private boolean autoPromoteBackupRefereeEnabled = false;
  // ...
}
```

Before the fix, a sync service doing:
```java
OrganizationSettings settings = organizationSettingsService.getOrCreate();  // cached, snapshot=stale
settings.setKnkvProgramSyncedAt(Instant.now());
// tx commit → UPDATE settings SET club_id=?, assignment_strategy=?, ..., auto_promote_...=?, knkv_program_synced_at=? WHERE id=?
```
…would clobber `auto_promote_backup_referee_enabled` with the cached value. With `@DynamicUpdate`:
```sql
UPDATE organization_settings SET knkv_program_synced_at=? WHERE id=?
```

**Regression Test Pattern** (see `apps/backend/src/test/java/.../OrganizationSettingsDynamicUpdateTest.java`):
```java
// Inside a single Hibernate session:
OrganizationSettings entity = repository.findById(id).orElseThrow();
// Hibernate snapshot for this entity now matches DB.

// Out-of-band UPDATE bypassing the session — DB advances, snapshot stays stale.
jdbcTemplate.update("UPDATE ... SET other_column = ? WHERE id = ?", newValue, id);

entity.setSomeUnrelatedColumn(...);
repository.saveAndFlush(entity);

// Without @DynamicUpdate: other_column has been clobbered back to the snapshot value.
// With @DynamicUpdate: other_column survives.
assertThat(jdbcTemplate.queryForObject("SELECT other_column FROM ...", ...)).isEqualTo(newValue);
```

**When to Apply**:
- ANY entity with multiple columns that can be independently updated by different code paths. Default to `@DynamicUpdate` for such entities; the cost is negligible and the safety is real.
- Specifically suspect: settings/configuration entities, entities with both user-editable fields and system-managed timestamps, entities loaded via `@Cacheable`.

**Other Project Entities Worth Auditing** (not yet annotated, may have the same risk — flag for future review):
- Any entity with both human-edited and machine-written columns.
- Run `grep -L "@DynamicUpdate" apps/backend/src/main/java/.../entity/*.java` after this feature merges to enumerate candidates.

**Source URLs**:
- https://docs.jboss.org/hibernate/orm/6.6/javadocs/org/hibernate/annotations/DynamicUpdate.html
- Vlad Mihalcea: "The best way to fix the Hibernate `MultipleBagFetchException`" (peripheral but discusses Hibernate's UPDATE-generation defaults)

**Applicability**: Any JPA entity that is read-modify-written and whose columns can be touched by more than one code path. Strongly recommended as a project-wide default for non-trivial mapped entities in this codebase.

---

### JPA Query Performance Anti-Patterns

**Date Added**: 2026-03-24
**Component Version**: Hibernate 6.x, Spring Boot 3.5

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: Glowroot APM production analysis (specs/129-fix-duplicate-eligible-teams-call)

**Summary**: Three JPA query anti-patterns were identified in production via Glowroot APM that caused significant performance degradation across portal and coordinator endpoints. Each has a well-established fix.

**Key Findings**:

**1. Cartesian Product from Multiple JOIN FETCH**
- Joining multiple `@OneToMany` collections in one query (e.g., `LEFT JOIN FETCH r.refereeTeamSettings LEFT JOIN FETCH r.unavailabilities`) creates a cartesian product: rows = collection1.size × collection2.size
- Fix: Use separate queries per collection within the same `@Transactional`. Hibernate's persistence context shares entity instances across queries, so all collections end up initialized on the same object.
- Example: `RefereeRepository.findByKeycloakUserId()` (team settings) + `findByKeycloakUserIdWithUnavailabilities()` called in sequence within `RefereePortalService.getProfile()`
- Example at scale: `RefereeEligibilityService.findEligibleRefereesForAllGames()` uses three separate queries for unavailabilities, relations, and team settings

**2. N+1 Query in Loops**
- Calling a repository query inside a `stream().map()` or `forEach()` loop (e.g., `findByGameAndStatusIn(game, statuses)` per game) causes N+1 queries
- Fix: Use batch query with `IN` clause (Spring Data derived: `findByGameInAndStatusIn(games, statuses)`) and build a `Map<Long, Entity>` for O(1) lookup
- Example: `RefereePortalService.enrichWithSwapData()` — replaced per-game swap query with single batch query + Map

**3. Lazy Loading During DTO Mapping**
- Accessing lazy-loaded associations (`game.getHomeTeam()`, `swap.getInitiator()`, `game.getVenue()`) during DTO construction triggers separate SQL queries per association per entity
- Fix: Use `JOIN FETCH` in the repository query to eagerly load all associations needed for mapping
- Example: `SwapRequestRepository.findByCurrentCandidateAndStatusWithDetails()` — eagerly fetches game (with teams + venue), initiator, and candidates

**Production Impact (measured)**:
| Endpoint | Before (avg) | Anti-pattern | Fix |
|----------|-------------|--------------|-----|
| `/api/portal/profile` | 399ms | Cartesian product | Split into 2 queries |
| `/api/portal/games` | 321ms | N+1 swap queries | Batch query + Map |
| `/api/portal/incoming-swap-requests` | 282ms | 5 lazy loads/request | JOIN FETCH |

**Source URLs**:
- Vlad Mihalcea: "The best way to fix the Hibernate MultipleBagFetchException"
- Hibernate docs: "Fetching strategies"

**Applicability**: Any JPA repository query that loads entities with multiple collections or maps entities to DTOs accessing lazy associations

---

## TimeFold Solver

### Multiple Planning Variables on Same Entity

**Date Added**: 2025-12-07
**Component Version**: TimeFold Solver 1.28.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/032-backup-referee-assignment

**Summary**: TimeFold supports multiple `@PlanningVariable` annotations on the same `@PlanningEntity`. Each variable is independently optimized and can have its own configuration.

**Key Findings**:
- Multiple `@PlanningVariable` annotations allowed on same entity
- Each variable can have different `valueRangeProviderRefs`
- Each variable can have different `allowsUnassigned` settings
- Each variable can have different `comparatorClass` for value ordering
- Variables are independently optimized by the solver

**Code Example**:
```java
@PlanningEntity
public class Game {
    @PlanningVariable(valueRangeProviderRefs = {"refereeRange"}, allowsUnassigned = true)
    private Referee referee;

    @PlanningVariable(valueRangeProviderRefs = {"refereeRange"}, allowsUnassigned = true)
    private Referee backupReferee;
}
```

**Source URLs**:
- MCP context7: /websites/docs_timefold_ai (topic: "multiple planning variables")
- TimeFold source: `core/src/test/.../TestdataMultiVarEntity.java` (v1.28.0)

**Applicability**: Any feature requiring multiple planning variables on the same entity

---

### Constraint Configuration

**Date Added**: 2025-12-05
**Component Version**: TimeFold Solver 1.28.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: Core architecture

**Summary**: Hard constraints must be satisfied, medium constraints minimize unassigned, soft constraints optimize
preferences.

**Key Findings**:
- Hard: Availability, qualifications (must be satisfied)
- Medium: Minimize unassigned referees
- Soft: Fairness distribution, preferences
- Configuration in `solverConfig.xml` and `application.properties`
- Use Glowroot APM to monitor solver performance

**Source URLs**:
- TimeFold documentation: docs.timefold.ai

**Applicability**: Any feature modifying solver constraints or planning entities

---

### Constraint Streams with Nullable Variables

**Date Added**: 2025-12-07
**Component Version**: TimeFold Solver 1.28.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/032-backup-referee-assignment

**Summary**: Use `forEachIncludingUnassigned` and null filters to handle planning variables with `allowsUnassigned = true`.

**Key Findings**:
- `forEachIncludingUnassigned(Entity.class)` includes entities with null planning variables
- Use `.filter(entity -> entity.getVariable() != null)` to only process assigned entities
- `forEach(Entity.class)` by default excludes entities with null planning variables
- Cross-variable constraints use join with equal/overlapping joiners

**Code Example**:
```java
// Penalize unassigned primary referees (but not backups)
constraintFactory.forEachIncludingUnassigned(Game.class)
    .filter(game -> !game.isPinned())
    .filter(game -> game.getReferee() == null)
    .penalize(HardMediumSoftBigDecimalScore.ONE_MEDIUM)
    .asConstraint("Null Appointment Referee");

// Apply constraint only to assigned backup referees
constraintFactory.forEach(Game.class)
    .filter(game -> game.getBackupReferee() != null)
    .join(Unavailability.class,
        equal(Game::getBackupReferee, Unavailability::getReferee),
        overlapping(Game::getStartTime, Game::getEndTime,
                   Unavailability::getStartTime, Unavailability::getEndTime))
    .penalize(HardMediumSoftBigDecimalScore.ONE_HARD)
    .asConstraint("Backup Referee Unavailability");
```

**Source URLs**:
- MCP context7: /websites/docs_timefold_ai (topic: "constraint stream filter planning variable null unassigned")

**Applicability**: Any constraint provider working with nullable planning variables

---

## Keycloak

### Admin REST API for Test Data Management

**Date Added**: 2025-12-06
**Component Version**: Keycloak 26.x
**Researched By**: specs/031-e2e-test-data

**Summary**: Use Keycloak Admin REST API directly with fetch() for managing test organizations and users. No npm packages needed.

**Key Findings**:
- Authenticate via `POST /realms/master/protocol/openid-connect/token` with `grant_type=password&client_id=admin-cli`
- Create organizations: `POST /admin/realms/{realm}/organizations` with `attributes.fullName` array
- Create users: `POST /admin/realms/{realm}/users` with `credentials` array
- Add member to org: `POST /admin/realms/{realm}/organizations/{id}/members` with raw `"{userId}"` body
- Assign role: `POST /admin/realms/{realm}/users/{id}/role-mappings/realm` with `[{ "name": "admin" }]`
- Organizations feature must be enabled (`KC_FEATURES: organization`)

**Code Example**:
```typescript
async function getAdminToken(): Promise<string> {
  const response = await fetch(`${KEYCLOAK_URL}/realms/master/protocol/openid-connect/token`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: 'grant_type=password&client_id=admin-cli&username=admin&password=<password>'
  });
  return (await response.json()).access_token;
}
```

**Source URLs**:
- Keycloak Admin REST API: https://www.keycloak.org/docs-api/latest/rest-api/index.html
- Keycloak Admin Client: https://github.com/keycloak/keycloak/blob/main/js/libs/keycloak-admin-client/README.md

**Applicability**: E2E test data management, automated user/organization provisioning

---

## Playwright (E2E Testing)

### Project Dependencies for Setup/Teardown

**Date Added**: 2025-12-06
**Component Version**: Playwright 1.56+
**Researched By**: specs/031-e2e-test-data

**Summary**: Use Playwright project dependencies with `dependencies` and `teardown` properties for global setup/teardown that appears in test reports with traces.

**Key Findings**:
- Define setup project with `testMatch: /global\.setup\.ts/`
- Link teardown via `teardown: 'cleanup'` property on setup project
- Other projects use `dependencies: ['setup']` to run after setup
- Better than `globalSetup`/`globalTeardown` functions: traces, reports, error handling
- Setup/teardown files use `import { test as setup } from '@playwright/test'`

**Code Example**:
```typescript
// playwright.config.ts
projects: [
  {
    name: 'setup',
    testMatch: /global\.setup\.ts/,
    teardown: 'cleanup',
  },
  {
    name: 'cleanup',
    testMatch: /global\.teardown\.ts/,
  },
  {
    name: 'local',
    dependencies: ['setup'],
    // ... rest of config
  },
]
```

**Source URLs**:
- Playwright Global Setup/Teardown: https://playwright.dev/docs/test-global-setup-teardown
- Playwright Projects: https://playwright.dev/docs/test-projects

**Applicability**: Any E2E test suite requiring setup/teardown with full visibility in reports

---

### Locator Best Practices

**Date Added**: 2025-12-05
**Component Version**: Playwright (latest)
**Researched By**: specs/012-e2e-test-environments

**Summary**: Use role-based locators (`getByRole`, `getByText`, `getByLabel`) instead of CSS selectors. Playwright does
NOT support CSS `:has-text()` pseudo-selector.

**Key Findings**:
- `page.locator('element:has-text("text")')` causes "Unknown pseudo selector" error
- Use `page.locator('element', { hasText: 'text' })` instead
- Prefer `getByRole('button', { name: 'Submit' })` over CSS selectors
- Use web-first assertions: `await expect(locator).toBeVisible()`
- `filter({ hasText: /regex/ })` for regex matching

**Source URLs**:
- Playwright locators documentation

**Applicability**: All E2E test files

---

## Java / Spring Boot

### OpenCSV Quoted Value Handling

**Date Added**: 2025-12-07
**Component Version**: OpenCSV 5.12.0
**Researched By**: specs/033-sportlink-web-import

**Summary**: OpenCSV's default CSVParser automatically handles RFC4180-style quoted values. No special configuration needed for double-quote enclosed fields.

**Key Findings**:
- Default quote character is `"` - works for most CSV exports including Sportlink Web
- Enclosing quotes are automatically stripped during parsing
- Embedded quotes escaped by double-quote (`""`) are handled correctly
- `CSVParserBuilder.withSeparator()` configures delimiter; quotes handled automatically
- No need for `RFC4180Parser` for standard quoted value scenarios

**Code Example**:
```java
// Standard configuration - handles quoted values automatically
CSVReader csvReader = new CSVReaderBuilder(reader)
    .withCSVParser(new CSVParserBuilder()
        .withSeparator(';')  // Configure delimiter only
        .build())
    .build();
```

**Source URLs**:
- [OpenCSV Official Documentation](https://opencsv.sourceforge.net/)
- [RFC4180Parser Javadoc](https://javadoc.io/static/com.opencsv/opencsv/4.2/com/opencsv/RFC4180Parser.html)

**Applicability**: Any CSV import functionality using OpenCSV

---

### OpenCSV CSVWriter with Custom Separator

**Date Added**: 2026-03-16
**Component Version**: OpenCSV 5.12.0
**Researched By**: specs/116-club-data-export

**Summary**: OpenCSV's `CSVWriter` supports custom separators for writing CSV files. Combined with UTF-8 BOM, this produces Excel-compatible output for Dutch locale.

**Key Findings**:
- Constructor: `CSVWriter(Writer, char separator, char quotechar, char escapechar, String lineEnd)`
- Use `';'` as separator for Dutch Excel compatibility
- UTF-8 BOM (`0xEF, 0xBB, 0xBF`) must be written to the output stream BEFORE wrapping with CSVWriter
- `writeNext(String[])` writes a single row; `writeNext(String[], false)` only quotes values containing special chars
- When writing to `ZipOutputStream`: flush the CSVWriter but don't close it (stream is owned by ZIP)
- `writeAll(List<String[]>)` for batch writing

**Code Example**:
```java
// Write UTF-8 BOM first
outputStream.write(new byte[]{(byte) 0xEF, (byte) 0xBB, (byte) 0xBF});

var writer = new OutputStreamWriter(outputStream, StandardCharsets.UTF_8);
var csvWriter = new CSVWriter(writer, ';', '"', '"', "\n");
csvWriter.writeNext(new String[]{"Naam", "E-mail"});  // Header
csvWriter.writeNext(new String[]{"Jan", "jan@club.nl"});
csvWriter.flush();  // Don't close when wrapping ZipOutputStream
```

**Source URLs**:
- [CSVWriter Javadoc](https://opencsv.sourceforge.net/apidocs/com/opencsv/CSVWriter.html)

**Applicability**: Any CSV export functionality using OpenCSV with semicolon separators

---

### Java 25 Upgrade

**Date Added**: 2025-12-13
**Component Version**: Java 25 (Eclipse Temurin 25), Spring Boot 3.5.8, TimeFold Solver 1.28.0, Glowroot 0.14.4

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/037-java25-upgrade

**Summary**: Java 25 upgrade is straightforward for Spring Boot applications. All major dependencies are compatible including Glowroot APM which was uncertain.

**Key Findings**:
- Eclipse Temurin 25 Docker images available: `maven:3.9-eclipse-temurin-25`, `eclipse-temurin:25-jre-alpine`
- Spring Boot 3.5.x officially supports Java 25 (documented in GitHub Issue #47245)
- TimeFold Solver 1.28.0 works on Java 25 (requires Java 17+, supports latest)
- Glowroot APM 0.14.4 IS compatible with Java 25 (contrary to initial concerns)
- Configuration changes only: `pom.xml`, `Dockerfile`, `.gitlab-ci.yml`
- No source code changes required

**Configuration Changes**:
```xml
<!-- pom.xml -->
<java.version>25</java.version>
```
```dockerfile
# Dockerfile
FROM maven:3.9-eclipse-temurin-25 AS builder
FROM eclipse-temurin:25-jre-alpine
```
```yaml
# .gitlab-ci.yml
backend-test:
  image: maven:3.9-eclipse-temurin-25
backend-build:
  image: maven:3.9-eclipse-temurin-25
```

**Source URLs**:
- [Docker Hub Maven Tags](https://hub.docker.com/_/maven)
- [Docker Hub Eclipse Temurin Tags](https://hub.docker.com/_/eclipse-temurin)
- [Spring Boot Java 25 Support](https://github.com/spring-projects/spring-boot/issues/47245)
- [TimeFold Solver Docs](https://docs.timefold.ai/timefold-solver/latest/introduction)

**Applicability**: Future Java version upgrades, CI/CD Docker image updates, Glowroot compatibility questions

---

### MapStruct Spring Integration

**Date Added**: 2025-12-15
**Component Version**: MapStruct 1.6.3, Spring Boot 3.5.8

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/041-mapstruct-dto-migration

**Summary**: MapStruct is the industry-standard compile-time code generator for type-safe bean mapping. Use `componentModel = SPRING` for Spring DI integration, `unmappedTargetPolicy = ERROR` for compile-time validation.

**Key Findings**:
- `@Mapper(componentModel = SPRING, injectionStrategy = CONSTRUCTOR)` generates Spring beans
- `unmappedTargetPolicy = ERROR` fails build on unmapped properties (compile-time validation)
- `nullValueIterableMappingStrategy = RETURN_DEFAULT` returns empty collections for null sources
- `@Context` annotation passes repository references for DTO-to-entity mapping
- `@AfterMapping` hooks resolve managed JPA entities from transient DTO references
- Full Java 16+ records support out of the box

**Code Example**:
```java
@MapperConfig(
    componentModel = MappingConstants.ComponentModel.SPRING,
    injectionStrategy = InjectionStrategy.CONSTRUCTOR,
    unmappedTargetPolicy = ReportingPolicy.ERROR,
    nullValueIterableMappingStrategy = NullValueIterableMappingStrategy.RETURN_DEFAULT
)
public interface MapStructConfig {}

@Mapper(config = MapStructConfig.class)
public interface TeamMapper {
    TeamDTO toDto(Team team);
    List<TeamDTO> toDtoList(Collection<Team> teams);
}
```

**Maven Configuration**:
```xml
<dependency>
    <groupId>org.mapstruct</groupId>
    <artifactId>mapstruct</artifactId>
    <version>1.6.3</version>
</dependency>
<!-- Add mapstruct-processor to annotationProcessorPaths -->
```

**Source URLs**:
- [MapStruct Reference Guide](https://mapstruct.org/documentation/stable/reference/html/)
- [MapStruct GitHub](https://github.com/mapstruct/mapstruct)
- [Baeldung - Ignoring Unmapped Properties](https://www.baeldung.com/mapstruct-ignore-unmapped-properties)

**Applicability**: Any entity-to-DTO mapping, replacing manual mapper classes, compile-time mapping validation

---

### PMD Static Analysis Maven Plugin

**Date Added**: 2025-12-15
**Component Version**: maven-pmd-plugin 3.28.0 (includes PMD 7.17.0)
**Researched By**: specs/042-pmd-static-analysis

**Summary**: PMD is a zero-infrastructure static code analyzer that integrates with Maven. Replaces SonarQube for simpler, offline-capable code quality checks.

**Key Findings**:
- Plugin version 3.28.0 bundles PMD 7.17.0 by default
- `pmd:check` goal runs during `verify` phase, fails build on violations
- `pmd:cpd-check` goal detects copy-paste violations (100+ token threshold)
- Use `rulesets/java/quickstart.xml` - curated selection with low false positives
- `failOnViolation=true` enforces zero-tolerance policy
- `analysisCache=true` enables incremental analysis for faster builds
- Reports generated at `target/pmd.xml`, `target/cpd.xml` (XML) and `target/reports/pmd.html`, `target/reports/cpd.html` (HTML via `mvn site`)

**Configuration Example**:
```xml
<plugin>
    <groupId>org.apache.maven.plugins</groupId>
    <artifactId>maven-pmd-plugin</artifactId>
    <version>3.28.0</version>
    <configuration>
        <rulesets>
            <ruleset>rulesets/java/quickstart.xml</ruleset>
        </rulesets>
        <failOnViolation>true</failOnViolation>
        <printFailingErrors>true</printFailingErrors>
        <minimumTokens>100</minimumTokens>
        <analysisCache>true</analysisCache>
        <targetJdk>25</targetJdk>
    </configuration>
    <executions>
        <execution>
            <goals>
                <goal>check</goal>
                <goal>cpd-check</goal>
            </goals>
        </execution>
    </executions>
</plugin>
```

**Suppression Methods**:
- Class/method level: `@SuppressWarnings("PMD.RuleName")`
- Inline: `// NOPMD - justification comment`

**Source URLs**:
- [Apache Maven PMD Plugin](https://maven.apache.org/plugins/maven-pmd-plugin/)
- [PMD Documentation](https://pmd.github.io/pmd/)
- [PMD Java Rules](https://pmd.github.io/pmd/pmd_rules_java.html)

**Applicability**: Java code quality enforcement, CI/CD build gates, offline code analysis

---

### TimeFold Travel Time Constraint Pattern

**Date Added**: 2025-12-18
**Component Version**: TimeFold Solver 1.28.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/050-solver-travel-time

**Summary**: Implement travel time constraints between consecutive assignments at different venues using a join with a lookup entity containing venue-pair travel times.

**Key Findings**:
- Use `@ProblemFactCollectionProperty` on planning solution to load travel time lookup data
- Join game pairs with VenueTravelTime using `filtering` joiner for venue pair matching
- Handle symmetric venue storage (venueA.id < venueB.id invariant) in matcher predicate
- Determine chronological order inside filter predicates (join order is by ID, not time)
- Use method references for BiPredicate/TriPredicate filters (PMD compliance)
- CPD-OFF/CPD-ON comments suppress intentional duplication in similar constraint patterns

**Code Pattern**:
```java
// In planning solution (e.g., Appointment.java)
@ProblemFactCollectionProperty
private List<VenueTravelTime> venueTravelTimes;

// In constraint provider
protected Constraint travelTimeConflict(ConstraintFactory constraintFactory) {
    return constraintFactory.forEachIncludingUnassigned(Game.class)
        .filter(game -> game.getReferee() != null)
        .filter(game -> game.getVenue() != null)
        .join(constraintFactory.forEachIncludingUnassigned(Game.class)
                .filter(game -> game.getReferee() != null)
                .filter(game -> game.getVenue() != null),
            equal(Game::getReferee),                           // Same referee
            equal(game -> game.getStartTime().toLocalDate()), // Same day
            lessThan(Game::getId))                            // Unique pairs
        .filter((g1, g2) -> !g1.getVenue().equals(g2.getVenue())) // Different venues
        .filter(this::isConsecutive)                             // Game1 ends <= Game2 starts
        .join(VenueTravelTime.class,
            filtering((g1, g2, tt) -> venuesMatch(g1.getVenue(), g2.getVenue(), tt)))
        .filter(this::insufficientTravelTime)                    // Gap < travel time
        .penalize(HardMediumSoftBigDecimalScore.ONE_HARD)
        .asConstraint("Travel Time Conflict");
}

// Helper: Matches venue pair regardless of storage order
private boolean venuesMatch(Venue v1, Venue v2, VenueTravelTime tt) {
    return (v1.equals(tt.getVenueA()) && v2.equals(tt.getVenueB()))
        || (v1.equals(tt.getVenueB()) && v2.equals(tt.getVenueA()));
}

// Helper: Check if games are consecutive (no overlap)
private boolean isConsecutive(Game g1, Game g2) {
    Game earlier = g1.getStartTime().isBefore(g2.getStartTime()) ? g1 : g2;
    Game later = earlier.equals(g1) ? g2 : g1;
    return !earlier.getEndTime().isAfter(later.getStartTime());
}

// Helper: Check if gap between games is less than required travel time
private boolean insufficientTravelTime(Game g1, Game g2, VenueTravelTime tt) {
    Game earlier = g1.getStartTime().isBefore(g2.getStartTime()) ? g1 : g2;
    Game later = earlier.equals(g1) ? g2 : g1;
    long gap = ChronoUnit.MINUTES.between(earlier.getEndTime(), later.getStartTime());
    return gap < tt.getTravelTimeMinutes();
}
```

**Testing Pattern**:
```java
// Use TimeFold ConstraintVerifier for isolated constraint testing
constraintVerifier.verifyThat(provider::travelTimeConflict)
    .given(venueA, venueB, travelTime, game1, game2)
    .penalizes(1);  // or .penalizesBy(expectedPenalty)
```

**Source URLs**:
- [TimeFold Constraint Streams](https://docs.timefold.ai/timefold-solver/latest/constraints-and-score/constraint-streams)
- Project implementation: `AppointmentConstraintProvider.java`

**Applicability**: Any constraint requiring travel time, distance, or duration between consecutive assignments at different locations

---

### Parent Referee Adjacent Game Constraint Pattern

**Date Added**: 2025-12-19
**Component Version**: TimeFold Solver 1.28.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/051-parent-ref-adjacent-games

**Summary**: Implement conditional constraints that check if a planning variable assignment is valid based on relationships in problem facts, using `ifNotExists` to penalize invalid states.

**Key Findings**:
- Use `ifNotExists` pattern to penalize when no valid adjacent game exists
- Filter by entity flag (`adjacentToChildGameOnly`) at start of stream
- Join with `Relation` problem facts using `filtering` joiner
- Existing `isConsecutive()` pattern adapted for adjacency checking
- Apply constraint to both primary and backup referee assignments
- Referees are always and only assigned to HOME games, so adjacency only applies to child's HOME games

**Code Pattern**:
```java
// Penalize parent referee not assigned adjacent to child's home game
constraintFactory.forEachIncludingUnassigned(Game.class)
    .filter(game -> game.getReferee() != null)
    .filter(game -> game.getReferee().isAdjacentToChildGameOnly())
    .join(Relation.class,
        equal(game -> game.getReferee(), Relation::getReferee),
        filtering((game, relation) -> relation.getRelationType() == RelationType.PARENT))
    .ifNotExists(Game.class,
        filtering((game, relation, childGame) ->
            childGame.getHomeTeam().equals(relation.getTeam()) &&
            isAdjacentOnSameDay(game, childGame)))
    .penalize(HardMediumSoftBigDecimalScore.ONE_HARD)
    .asConstraint("Parent Referee Not Adjacent to Child Game");
```

**Source URLs**:
- TimeFold Constraint Streams: https://docs.timefold.ai/timefold-solver/latest/constraints-and-score/score-calculation
- Local source inspection: timefold-solver/core/src/test/.../AbstractQuadConstraintStreamTest.java

**Applicability**: Any constraint requiring conditional penalties based on relationships between planning entities and problem facts

---

### Spring Boot Actuator Loggers Endpoint

**Date Added**: 2025-12-20
**Component Version**: Spring Boot 3.5.8

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/052-runtime-log-levels

**Summary**: Spring Boot Actuator provides built-in `/actuator/loggers` endpoint for viewing and modifying log levels at runtime without application restart. Combine with `management.server.address=127.0.0.1` for localhost-only security.

**Key Findings**:
- `GET /actuator/loggers` - Returns all loggers with configured and effective levels
- `GET /actuator/loggers/{name}` - Returns specific logger configuration
- `POST /actuator/loggers/{name}` with `{"configuredLevel": "DEBUG"}` - Sets log level
- Valid levels: TRACE, DEBUG, INFO, WARN, ERROR, FATAL, OFF, null (reset)
- Expose via: `management.endpoints.web.exposure.include=health,info,loggers`
- Localhost security: `management.server.port=8082` + `management.server.address=127.0.0.1`
- Separate port required when specifying address (Spring Boot constraint)

**Code Example**:
```properties
# application.properties
management.endpoints.web.exposure.include=health,info,loggers
management.server.port=8082
management.server.address=127.0.0.1
```

```bash
# View all loggers
curl http://localhost:8082/actuator/loggers | jq

# Change log level
curl -X POST http://localhost:8082/actuator/loggers/ROOT \
  -H "Content-Type: application/json" \
  -d '{"configuredLevel": "DEBUG"}'
```

**Source URLs**:
- [Spring Boot Actuator Loggers](https://docs.spring.io/spring-boot/reference/actuator/endpoints.html#actuator.endpoints.loggers)
- MCP context7: /websites/spring_io_spring-boot

**Applicability**: Runtime log level management, production troubleshooting, debugging without restart

---

### User Action Logging with OncePerRequestFilter and MDC

**Date Added**: 2025-12-20
**Component Version**: Spring Boot 3.5.8, SLF4J 2.0.x

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/053-user-action-logging

**Summary**: Use `OncePerRequestFilter` with SLF4J MDC for request-level user action logging. MDC provides ThreadLocal context that flows through all log statements. Clear MDC in finally block to prevent context leakage.

**Key Findings**:
- `OncePerRequestFilter` guarantees single execution per request (handles filter chain dispatching)
- MDC uses `%X{key}` pattern in Logback configuration (e.g., `%X{tenant}`, `%X{user}`)
- Must clear MDC in finally block to prevent context leaking to thread pool reuse
- Order filter at `Ordered.LOWEST_PRECEDENCE` to run after security filters
- Exclude actuator endpoints to reduce log noise
- CommonsRequestLoggingFilter not suitable - logs request body (security risk)

**Code Example**:
```java
@Component
@Order(Ordered.LOWEST_PRECEDENCE)
public class UserActionLoggingFilter extends OncePerRequestFilter {

    @Override
    protected void doFilterInternal(HttpServletRequest request,
            HttpServletResponse response, FilterChain chain) {
        try {
            MDC.put("tenant", TenantContext.getCurrentTenant());
            MDC.put("user", TenantContext.getCurrentUsername());
            log.info("{} {} - {} ({})",
                request.getMethod(), request.getRequestURI(),
                MDC.get("user"), MDC.get("tenant"));
            chain.doFilter(request, response);
        } finally {
            MDC.clear();
        }
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        return request.getRequestURI().startsWith("/actuator");
    }
}
```

**Source URLs**:
- [Spring Boot Logging](https://docs.spring.io/spring-boot/reference/features/logging.html)
- MCP context7: /websites/spring_io_spring-boot_3_5

**Applicability**: Request logging, audit trails, user action tracking, debugging production issues

---

### TimeFold ConstraintWeightOverrides for Runtime Constraint Configuration

**Date Added**: 2025-12-21
**Component Version**: TimeFold Solver 1.28.0

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/054-assignment-strategy-config

**Summary**: Use `ConstraintWeightOverrides` to dynamically enable/disable constraints at runtime. Setting a constraint's weight to `ZERO` effectively disables it without modifying constraint logic.

**Key Findings**:
- Add `ConstraintWeightOverrides<Score>` field to `@PlanningSolution` class
- Use `ConstraintWeightOverrides.of(Map.of("Constraint Name", Score.ZERO))` to disable specific constraints
- Use `ConstraintWeightOverrides.none()` when no overrides needed
- Constraint names must exactly match `asConstraint("Name")` in ConstraintProvider
- `DefaultConstraintWeightOverrides` uses `TreeMap` for consistent ordering
- `OverridesBasedConstraintWeightSupplier` reads overrides and applies to constraints
- Zero-weight constraints are skipped entirely (no execution overhead)

**Code Example**:
```java
// In @PlanningSolution class
@PlanningSolution
public class Appointment {
    private ConstraintWeightOverrides<HardMediumSoftBigDecimalScore> constraintWeightOverrides;

    public Appointment() {
        this.constraintWeightOverrides = ConstraintWeightOverrides.none();
    }

    // getter/setter
}

// When building the problem
if (settings.getStrategy() == Strategy.FALLBACK_ONLY) {
    ConstraintWeightOverrides<HardMediumSoftBigDecimalScore> overrides =
        ConstraintWeightOverrides.of(Map.of(
            "Prefer Multiple Games Per Day",
            HardMediumSoftBigDecimalScore.ZERO
        ));
    appointment.setConstraintWeightOverrides(overrides);
}
```

**Source URLs**:
- [TimeFold Constraint Configuration](https://docs.timefold.ai/timefold-solver/latest/constraints-and-score/constraint-configuration)
- MCP context7: /websites/docs_timefold_ai-timefold-solver-latest
- Local source: `timefold-solver/core/src/main/java/ai/timefold/solver/core/api/domain/solution/ConstraintWeightOverrides.java`

**Applicability**: Runtime constraint weight modification, tenant-specific constraint configuration, feature flags for constraints

---

## Docker / Infrastructure

### Dozzle Docker Log Viewer

**Date Added**: 2025-12-24
**Component Version**: amir20/dozzle:latest
**Researched By**: specs/065-dozzle-log-viewer

**Summary**: Dozzle is a lightweight, open-source real-time Docker log viewer. Integrate with nginx basic auth using `forward-proxy` auth provider.

**Key Findings**:
- `DOZZLE_FILTER` environment variable filters containers using Docker filter syntax
- `DOZZLE_AUTH_PROVIDER: forward-proxy` trusts upstream (nginx) authentication
- Mount Docker socket read-only: `/var/run/docker.sock:/var/run/docker.sock:ro`
- `DOZZLE_NO_ANALYTICS: "true"` disables anonymous analytics
- Default port is 8080, no external exposure needed when behind nginx
- No shell access or container actions by default (security)

**Code Example**:
```yaml
# docker-compose.prod.yml
dozzle:
  image: amir20/dozzle:latest
  volumes:
    - /var/run/docker.sock:/var/run/docker.sock:ro
  environment:
    DOZZLE_FILTER: "name=myapp"
    DOZZLE_AUTH_PROVIDER: forward-proxy
    DOZZLE_NO_ANALYTICS: "true"
  networks:
    - app_network
  restart: unless-stopped
```

```nginx
# nginx location block
upstream dozzle {
    server dozzle:8080;
}

location /logs {
    auth_basic "Log Viewer Access";
    auth_basic_user_file /etc/nginx/.htpasswd;

    proxy_pass http://dozzle;
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
}
```

**Source URLs**:
- [Dozzle Documentation](https://dozzle.dev/guide/getting-started)
- MCP context7: /amir20/dozzle

**Applicability**: Docker log viewing, container monitoring, real-time log streaming

---

### Keycloak Admin Client SDK Organization Management

**Date Added**: 2025-12-25
**Component Version**: keycloak-admin-client 26.0.7
**Researched By**: specs/067-organization-admin-api

**Summary**: Use the Keycloak Admin Client SDK's fluent API for type-safe organization management. Access via `keycloak.realm(realm).organizations()` to get `OrganizationsResource` for CRUD operations.

**Key Findings**:
- SDK handles token lifecycle automatically (acquisition, caching, refresh)
- `OrganizationsResource` for collection operations: `create()`, `list()`, `search()`
- `OrganizationResource` for single org operations: `toRepresentation()`, `update()`, `delete()`, `members()`
- `OrganizationMembersResource` for member management: `list()`, `search()`, `count()`, `member()`
- Store custom data in `attributes` map (e.g., `"fullName" -> List.of("Display Name")`)
- SDK throws JAX-RS exceptions: `NotFoundException`, `ForbiddenException`, `ProcessingException`
- Use `OrganizationDomainRepresentation` for domain management

**Code Example**:
```java
// Access organizations
OrganizationsResource orgsResource = keycloak.realm("scheidsrechters").organizations();

// List all organizations (with pagination)
List<OrganizationRepresentation> orgs = orgsResource.list(0, 100);

// Get single organization
OrganizationRepresentation org = orgsResource.get(orgId).toRepresentation();

// Get fullName from attributes
String fullName = org.getAttributes()
    .getOrDefault("fullName", List.of(""))
    .stream()
    .findFirst()
    .orElse(org.getName());

// Create organization
OrganizationRepresentation newOrg = new OrganizationRepresentation();
newOrg.setName("my-org");
newOrg.setAttributes(Map.of("fullName", List.of("My Organization")));
Response response = orgsResource.create(newOrg);
String orgId = response.getLocation().getPath().replaceAll(".*/([^/]+)$", "$1");

// List members
List<MemberRepresentation> members = orgsResource.get(orgId).members().list(0, 100);
```

**Exception Handling**:
```java
try {
    OrganizationRepresentation org = keycloak.realm(realm)
        .organizations().get(orgId).toRepresentation();
} catch (NotFoundException e) {
    throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Organization not found");
} catch (ProcessingException e) {
    throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Keycloak unavailable");
}
```

**Source URLs**:
- MCP context7: /keycloak/keycloak-client (topic: organization admin client)
- MCP context7: /websites/keycloak_docs-api_rest-api (topic: organizations)
- Local source: `keycloak/integration/admin-client/src/main/java/org/keycloak/admin/client/resource/OrganizationsResource.java`

**Applicability**: Organization/tenant management, multi-tenancy setup, user organization membership

---

### Spring Boot SseEmitter for Server-Sent Events

**Date Added**: 2025-12-26
**Component Version**: Spring Boot 3.5.8

_Verified still current under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x by feature 150 (2026-05-23); no API drift observed at the call sites used (`SseEmitter`, `SseEventBuilder`, `onCompletion/Timeout/Error`)._
**Researched By**: specs/068-realtime-solver-progress; re-verified by docs/features/150-live-solver-preview

**Summary**: Use `SseEmitter` for streaming real-time updates from backend to frontend. SseEmitter is part of spring-boot-starter-web and provides SSE support out of the box.

**Key Findings**:
- `SseEmitter` constructor accepts timeout in milliseconds: `new SseEmitter(120_000L)`
- Return `SseEmitter` from controller method to keep connection open
- Use `emitter.send()` to push events, `emitter.complete()` when done
- Use `SseEmitter.event().name().id().data()` builder for structured events
- Configure lifecycle handlers: `onCompletion()`, `onTimeout()`, `onError()`
- Content-Type is automatically set to `text/event-stream`

**Code Example**:
```java
@GetMapping("/sse/events")
public SseEmitter streamEvents() {
    SseEmitter emitter = new SseEmitter(120_000L); // 2 min timeout

    emitter.onCompletion(() -> cleanup());
    emitter.onTimeout(() -> handleTimeout());
    emitter.onError(e -> handleError(e));

    executor.execute(() -> {
        try {
            emitter.send(SseEmitter.event()
                .name("progress")
                .id("1")
                .data(payload));
            emitter.complete();
        } catch (IOException e) {
            emitter.completeWithError(e);
        }
    });

    return emitter;
}
```

**Source URLs**:
- [HowToDoInJava - Spring Boot SseEmitter](https://howtodoinjava.com/spring-boot/spring-async-controller-sseemitter/)
- [Baeldung - Spring Server-Sent Events](https://www.baeldung.com/spring-server-sent-events)

**Applicability**: Real-time progress updates, live notifications, streaming data to browser

---

### TimeFold Solver Progress Events

**Date Added**: 2025-12-26
**Component Version**: TimeFold Solver 1.28.0

_Verified still current under Spring Boot 4.0.6 / TimeFold 2.1.0 by feature 150 (2026-05-23); `SolverManager.solveBuilder().withBestSolutionEventConsumer` works as documented and is exercised in production via `AppointmentService.executeSolve`._
**Researched By**: specs/068-realtime-solver-progress; re-verified by docs/features/150-live-solver-preview

**Summary**: Use `SolverJobBuilder` fluent API with event consumers to receive real-time score updates during solving. Built-in throttling via Semaphore skips intermediate events if consumer is slow.

**Key Findings**:
- `withBestSolutionEventConsumer()` - Called each time a better solution is found
- `withFirstInitializedSolutionEventConsumer()` - Called once after construction heuristic
- `withSolverJobStartedEventConsumer()` - Called once when solver starts
- `withFinalBestSolutionEventConsumer()` - Called once at completion
- Event consumer runs on separate thread (non-blocking to solver)
- Built-in throttling: skips intermediate events if consumer is busy (Semaphore-based)
- `NewBestSolutionEvent` provides `solution()` and `producerId()`
- `SolverJob` provides `getSolvingDuration()`, `getScoreCalculationCount()`, `getSolverStatus()`

**Code Example**:
```java
SolverJob<Appointment, UUID> solverJob = solverManager.solveBuilder()
    .withProblemId(problemId)
    .withProblem(appointment)
    .withBestSolutionEventConsumer(event -> {
        var score = event.solution().getScore();
        var producer = event.producerId().simpleProducerName();
        // Send update to frontend
    })
    .withFinalBestSolutionEventConsumer(event -> {
        // Handle completion
    })
    .withExceptionHandler((id, throwable) -> {
        // Handle errors
    })
    .run();
```

**Source URLs**:
- Local source: `timefold-solver/core/src/main/java/ai/timefold/solver/core/api/solver/SolverJobBuilder.java`
- Local source: `timefold-solver/core/src/main/java/ai/timefold/solver/core/impl/solver/ConsumerSupport.java`

**Applicability**: Real-time solver progress updates, score monitoring during optimization

---

### Browser EventSource API for SSE

**Date Added**: 2025-12-26
**Component Version**: Native browser API (ES6+)

_Verified still current by feature 150 (2026-05-23). Coordinator frontend continues to use `@microsoft/fetch-event-source` (linked in this entry's Source URLs) because the native `EventSource` cannot send the `Authorization: Bearer` header needed by `/api/appointments/solve/progress`. No API drift._
**Researched By**: specs/068-realtime-solver-progress; re-verified by docs/features/150-live-solver-preview

**Summary**: Use native `EventSource` API to consume Server-Sent Events in Angular. Wrap in RxJS Observable for seamless integration. No additional dependencies needed.

**Key Findings**:
- Native API: `new EventSource(url)` opens SSE connection
- Auto-reconnect: Browser automatically reconnects on connection loss
- Events: `onmessage`, `onerror`, `onopen` handlers
- `Last-Event-ID` header sent on reconnect for resumption
- `readyState`: CONNECTING (0), OPEN (1), CLOSED (2)
- `close()` method to terminate connection
- Limitation: No custom headers support (use cookies for auth)

**Code Example**:
```typescript
subscribeToProgress(): Observable<SolverProgress> {
  return new Observable(subscriber => {
    const es = new EventSource('/api/sse/progress');

    es.onmessage = (event) => {
      const data = JSON.parse(event.data);
      subscriber.next(data);
      if (data.status === 'COMPLETE') {
        es.close();
        subscriber.complete();
      }
    };

    es.onerror = () => {
      if (es.readyState === EventSource.CLOSED) {
        subscriber.error(new Error('Connection closed'));
      }
      // Otherwise auto-reconnecting
    };

    return () => es.close();
  });
}
```

**Source URLs**:
- [MDN - EventSource](https://developer.mozilla.org/en-US/docs/Web/API/EventSource)
- [Azure fetch-event-source](https://github.com/azure/fetch-event-source) (for POST/custom headers)

**Applicability**: Real-time updates in Angular, live data streaming, progress indicators

---

### Spring Cache Cross-Service Eviction Pattern

**Date Added**: 2025-12-28
**Component Version**: Spring Boot 3.5.8, Caffeine 3.2.x

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/073-cache-eligible-teams

**Summary**: Use programmatic cache eviction via injected `CacheManager` when cache needs to be invalidated from a different service than where it's defined. `@CacheEvict` only works within the same class due to Spring AOP proxy limitations.

**Key Findings**:
- `@CacheEvict` annotation only works when called from outside the class (Spring AOP proxy requirement)
- For cross-service eviction, inject `CacheManager` and call `cache.clear()` programmatically
- Use `allEntries = true` on `@CacheEvict` to clear all tenant entries (simpler than tenant-specific eviction)
- Combine multiple `@CacheEvict` using `@Caching` annotation for services managing multiple caches
- Include debug logging on cache eviction for troubleshooting

**Code Example (Same Service - Annotation)**:
```java
@Caching(evict = {
    @CacheEvict(value = CacheConfiguration.CACHE_HOME_TEAMS, allEntries = true),
    @CacheEvict(value = CacheConfiguration.CACHE_TEAMS, allEntries = true),
    @CacheEvict(value = CacheConfiguration.CACHE_ELIGIBLE_TEAMS, allEntries = true)
})
@Transactional
public Team save(Team team) {
    logger.debug("Evicting caches due to team save");
    // ... save logic
}
```

**Code Example (Cross-Service - Programmatic)**:
```java
@Service
public class RefereeTeamSettingService {
    private final CacheManager cacheManager;

    public RefereeTeamSettingService(CacheManager cacheManager) {
        this.cacheManager = cacheManager;
    }

    public RefereeTeamSetting save(RefereeTeamSetting setting) {
        RefereeTeamSetting saved = repository.save(setting);
        evictEligibleTeamsCache();
        return saved;
    }

    private void evictEligibleTeamsCache() {
        Cache cache = cacheManager.getCache(CacheConfiguration.CACHE_ELIGIBLE_TEAMS);
        if (cache != null) {
            cache.clear();
            logger.debug("Evicted eligible-teams cache");
        }
    }
}
```

**Source URLs**:
- [Spring Boot Caching Reference](https://docs.spring.io/spring-boot/3.5/-SNAPSHOT/reference/io/caching)
- Project implementation: `GameService.java`, `TeamService.java`

**Applicability**: Any service that needs to invalidate caches managed by another service

---

### Angular Signal-Based Service Caching

**Date Added**: 2025-12-30
**Component Version**: Angular 20.3.15
**Researched By**: specs/076-signal-cache-refactor

**Summary**: Use Angular signals for in-memory service caching with load-once semantics. Pattern uses `signal()` for state, `computed()` for derived values, and `auth:logout` event listener for cache clearing.

**Key Findings**:
- Use `signal<T[]>([])` for data, `signal(false)` for loading/loaded/error states
- Expose readonly signals via `.asReadonly()` for public API
- Use `computed()` for derived state like `hasData`, `isEmpty`
- Implement load-once guard: `if (this._loaded() || this._loading()) return;`
- Optimistic updates: capture previous state, update signal, rollback on error
- Cache clearing: `window.addEventListener('auth:logout')` pattern from GamesService
- Angular's experimental `resource()` API is NOT recommended for simple caching

**Code Example**:
```typescript
@Injectable({ providedIn: 'root' })
export class CachedService {
  // Private writable signals
  private readonly _data = signal<Item[]>([]);
  private readonly _loading = signal(false);
  private readonly _loaded = signal(false);
  private readonly _error = signal<string | null>(null);

  // Public readonly signals
  readonly data = this._data.asReadonly();
  readonly loading = this._loading.asReadonly();
  readonly loaded = this._loaded.asReadonly();
  readonly error = this._error.asReadonly();

  // Computed signals
  readonly hasData = computed(() => this._data().length > 0);

  constructor() {
    window.addEventListener('auth:logout', () => this.clearCache());
  }

  loadData(): void {
    if (this._loaded() || this._loading()) return; // Load-once guard
    this._loading.set(true);
    this.http.get<Item[]>('/api/items').subscribe({
      next: (data) => {
        this._data.set(data);
        this._loaded.set(true);
        this._loading.set(false);
      },
      error: (err) => {
        this._error.set(err.message);
        this._loading.set(false);
      }
    });
  }

  clearCache(): void {
    this._data.set([]);
    this._loading.set(false);
    this._loaded.set(false);
    this._error.set(null);
  }
}
```

**Template Usage**:
```html
@if (service.loading()) { <app-loading-indicator /> }
@if (service.hasData()) {
  @for (item of service.data(); track item.id) {
    <app-item [item]="item" />
  }
}
```

**Source URLs**:
- MCP context7: /angular/angular/20.0.0 (signal primitives)
- Project pattern: `SolverProgressComponent` (proven signal usage)

**Applicability**: Any frontend service needing in-memory caching with load-once semantics

---

### Cache Metrics Monitoring with Micrometer

**Date Added**: 2025-12-31
**Component Version**: Spring Boot 3.5.8, Caffeine 3.x, Micrometer (included with Actuator)

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/080-cache-metrics-monitoring

**Summary**: Spring Boot Actuator auto-instruments Caffeine caches with Micrometer metrics when `management.metrics.cache.enabled=true`. Access native Caffeine `CacheStats` programmatically via `CaffeineCache.getNativeCache().stats()`.

**Key Findings**:
- Enable via `management.metrics.cache.enabled=true` in application.properties
- Add `metrics` to actuator exposure: `management.endpoints.web.exposure.include=health,info,loggers,metrics`
- Micrometer exposes `cache.*` metrics: `cache.gets`, `cache.puts`, `cache.evictions`, `cache.size`
- Tag filtering: `?tag=cache:venues&tag=result:hit`
- Programmatic access: `((CaffeineCache) cache).getNativeCache().stats()` returns `CacheStats`
- `CacheStats` methods: `hitCount()`, `missCount()`, `hitRate()` (0-1 ratio), `evictionCount()`
- Use `@Scheduled(fixedRateString = "${property}")` for configurable logging interval
- `.recordStats()` already enabled on all Caffeine caches in CacheConfiguration

**Code Example (Scheduled Logging)**:
```java
@Scheduled(fixedRateString = "${cache.metrics.log.interval-ms:300000}")
public void logCacheStatistics() {
    for (String cacheName : cacheManager.getCacheNames()) {
        Cache cache = cacheManager.getCache(cacheName);
        var caffeineCache = (Cache<Object, Object>)
            ((CaffeineCache) cache).getNativeCache();
        var stats = caffeineCache.stats();
        log.info("{}: {} hits, {} misses, {}% hit rate",
            cacheName, stats.hitCount(), stats.missCount(),
            String.format("%.2f", stats.hitRate() * 100));
    }
}
```

**Code Example (Admin Endpoint)**:
```java
@RestController
@RequestMapping("/api/admin/cache-stats")
@PreAuthorize("hasRole('ADMIN')")
public class CacheAdminController {
    @GetMapping
    public List<CacheStatisticsDTO> getCacheStatistics() {
        return cacheManager.getCacheNames().stream()
            .map(name -> toCacheStatisticsDTO(name, cacheManager.getCache(name)))
            .toList();
    }
}
```

**Source URLs**:
- MCP context7: /spring-projects/spring-boot (Actuator Metrics > Cache Metrics)
- MCP context7: /ben-manes/caffeine (Statistics wiki)

**Applicability**: Cache performance monitoring, operational dashboards, cache tuning

---

### Spring Application Events for Domain Events

**Date Added**: 2026-01-02
**Component Version**: Spring Boot 3.5.8, Spring Framework 6.x

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/089-org-club-event

**Summary**: Use Spring's `ApplicationEventPublisher` for synchronous domain event publishing. Create immutable event records, publish via injected publisher, and handle with `@EventListener` annotated methods.

**Key Findings**:
- Define events as Java records: `public record MyEvent(String id, String data) {}`
- Inject `ApplicationEventPublisher` and call `publisher.publishEvent(event)`
- Handle events with `@EventListener` annotation on any Spring `@Component` method
- Events are synchronous by default (same thread, same transaction)
- Use `@Async` on listener for asynchronous processing (requires `@EnableAsync`)
- Exception in listener propagates to publisher unless caught explicitly
- For decoupling: catch and log exceptions in listener to avoid failing the source operation

**Code Example (Event Definition)**:
```java
// Immutable event record
public record OrganizationCreatedEvent(
    String organizationId,
    String organizationName,
    String clubId  // nullable
) {}
```

**Code Example (Publisher)**:
```java
@Service
public class OrganizationAdminService {
    private final ApplicationEventPublisher eventPublisher;

    public OrganizationDTO create(OrganizationDTO dto) {
        // ... create in Keycloak ...
        String createdId = extractId(response);

        // Publish domain event
        eventPublisher.publishEvent(new OrganizationCreatedEvent(
            createdId, dto.name(), dto.clubId()
        ));

        return findById(createdId);
    }
}
```

**Code Example (Listener)**:
```java
@Component
public class OrganizationCreatedEventListener {
    private final OrganizationSettingsService settingsService;

    @EventListener
    public void handleOrganizationCreated(OrganizationCreatedEvent event) {
        try {
            settingsService.createWithClubId(event.organizationId(), event.clubId());
            logger.info("Created settings for org={}", event.organizationId());
        } catch (Exception e) {
            // Log but don't propagate - don't fail org creation
            logger.error("Failed to create settings: {}", e.getMessage());
        }
    }
}
```

**Testing Pattern**:
```java
@ExtendWith(MockitoExtension.class)
class ListenerTest {
    @Mock ApplicationEventPublisher publisher;
    @Mock SettingsService service;
    @InjectMocks Listener listener;

    @Test
    void shouldHandleEvent() {
        var event = new MyEvent("id", "data");
        listener.handleMyEvent(event);
        verify(service).process("id", "data");
    }

    @Test
    void shouldNotPropagateException() {
        doThrow(new RuntimeException("DB error")).when(service).process(any(), any());
        assertDoesNotThrow(() -> listener.handleMyEvent(event));
    }
}
```

**Source URLs**:
- [Spring Events Documentation](https://docs.spring.io/spring-framework/reference/core/beans/context-introduction.html#context-functionality-events)
- [Baeldung - Spring Events](https://www.baeldung.com/spring-events)

**Applicability**: Domain event patterns, decoupling services, initializing related data on entity creation

---

### Keycloak Custom Email Theme Deployment

**Date Added**: 2026-01-06
**Component Version**: Keycloak 26.4.7
**Researched By**: specs/095-dutch-email-templates

**Summary**: Deploy custom email themes via Docker volume mount using Keycloak's theme inheritance mechanism. Only override message properties, inherit FreeMarker templates from base theme.

**Key Findings**:
- Theme directory structure: `themes/{theme-name}/email/theme.properties` + `messages/messages_{locale}.properties`
- Volume mount: `./keycloak-config/themes:/opt/keycloak/themes`
- `theme.properties` with `parent=base` inherits all templates from base theme
- Set `emailTheme` property in realm configuration to activate
- Dutch pluralization uses Java ChoiceFormat: `{0,choice,0#minuten|1#minuut|1<minuten}`
- Use typographic quotes `'` `'` instead of single quotes (MessageFormat escape issue)

**Code Example**:
```properties
# theme.properties
parent=base
locales=nl

# messages_nl.properties
emailVerificationSubject=Bevestig je e-mailadres
emailVerificationBody=Iemand heeft een {2} account aangemaakt met dit e-mailadres. Als jij dit was, klik dan op de onderstaande link om je e-mailadres te bevestigen.\n\n{0}\n\nDeze link vervalt over {3}.\n\nJe kunt dit bericht negeren als je dit account niet hebt aangemaakt.
```

**Docker Configuration**:
```yaml
# docker-compose.yml
keycloak:
  volumes:
    - ./keycloak-config/themes:/opt/keycloak/themes

# scheidsrechters-realm.json
{
  "emailTheme": "scheidsrechters"
}
```

**Source URLs**:
- [Keycloak Theme Interface API](https://www.keycloak.org/docs-api/latest/javadocs/org/keycloak/theme/Theme.html)
- [Keycloak Translation Guidelines](https://github.com/keycloak/keycloak/blob/main/docs/translation.md)

**Applicability**: Custom email branding, localization, informal/formal tone customization, multi-tenant email themes

---

### Angular 21 Upgrade (from Angular 20)

**Date Added**: 2026-01-09
**Component Version**: Angular 21.x, keycloak-angular 21.x
**Researched By**: specs/098-angular-21-update

**Summary**: Angular 21 introduces Vitest as the default test runner (replacing Karma), automatic HttpClient injection, and zoneless change detection as default for new apps. Existing apps upgrading from Angular 20 require Karma→Vitest migration but can retain zone.js.

**Key Findings**:
- Karma replaced by Vitest - use `ng generate @angular/core:karma-to-vitest` schematic
- HttpClient automatically injected - keep `provideHttpClient()` if using `withInterceptors()`
- Zoneless default for new apps only - existing apps keep zone.js
- HammerJS support removed (was deprecated in Angular 20)
- `SimpleChanges` now generic for better TypeScript type checking
- `HttpResponse` and `HttpErrorResponse` expose new `responseType` property

**Breaking Changes**:
| Change | Impact | Migration |
|--------|--------|-----------|
| Karma → Vitest | HIGH | Run `ng generate @angular/core:karma-to-vitest` |
| HttpClient auto-inject | LOW | Keep `provideHttpClient()` if using options |
| Zoneless default | NONE | Only affects new `ng new` apps |
| HammerJS removed | NONE | Only if used |

**Migration Commands**:
```bash
# Step 1: Update core
npx ng update @angular/cli@21 @angular/core@21

# Step 2: Update keycloak-angular
npm install keycloak-angular@21

# Step 3: Migrate tests
npx ng generate @angular/core:karma-to-vitest

# Step 5: Verify
npx ng build --configuration=production
npx ng test --watch=false
```

**keycloak-angular 21 Compatibility**:
- Version 21.x.x for Angular 21.x
- keycloak-js 18-26 peer dependency (same as v20)
- Same API: `provideKeycloak()`, `withAutoRefreshToken()`, `includeBearerTokenInterceptor`

**Source URLs**:
- [Angular Update Guide](https://angular.dev/update-guide)
- [Angular 21 What's New](https://angular.love/angular-21-whats-new/)
- [keycloak-angular GitHub](https://github.com/mauriciovigolo/keycloak-angular)
- [Angular 20 to 21 Upgrade Guide](https://www.yeou.dev/articulos/angular21-upgrade)

**Applicability**: Any Angular 20 to 21 upgrade, Karma to Vitest migration, keycloak-angular version updates

---

### Vitest Migration from Karma/Jasmine

**Date Added**: 2026-01-09
**Component Version**: Angular 21.x, Vitest 3.x, @angular/build 21.x
**Researched By**: specs/099-vitest-migration

**Summary**: Complete migration guide for converting Angular frontend tests from Karma/Jasmine to Vitest, including spy pattern conversions, async testing migration, and CI configuration.

**Key Findings**:
- Angular 21 uses `@angular/build:unit-test` builder (replaces `@angular/build:karma`)
- Automated schematic: `ng generate @schematics/angular:refactor-jasmine-vitest`
- DOM emulation via `jsdom` (no browser process needed)
- JUnit XML via built-in reporter: `reporters: ['junit']`

**Spy Pattern Conversions**:
| Jasmine | Vitest |
|---------|--------|
| `jasmine.createSpy()` | `vi.fn()` |
| `jasmine.createSpyObj('name', ['method'])` | `{ method: vi.fn() }` |
| `.and.returnValue(x)` | `.mockReturnValue(x)` |
| `.and.returnValue(Promise.resolve(x))` | `.mockResolvedValue(x)` |
| `.and.callFake(fn)` | `.mockImplementation(fn)` |

**Async Testing Conversions**:
| Zone.js | Vitest |
|---------|--------|
| `fakeAsync(() => { ... })` | `() => { vi.useFakeTimers(); ... vi.useRealTimers(); }` |
| `tick(ms)` | `vi.advanceTimersByTime(ms)` |
| `flush()` | `vi.runAllTimers()` |

**Configuration Files**:
- `vitest.config.ts`: Test environment, reporters, output paths
- `angular.json`: Builder set to `@angular/build:unit-test`
- `tsconfig.spec.json`: Types changed from `["jasmine"]` to `["vitest/globals"]`

**Source URLs**:
- [Angular Vitest Migration Guide](https://angular.dev/guide/testing/migrating-to-vitest)
- [Vitest Documentation](https://main.vitest.dev)

**Applicability**: Angular 21+ projects migrating from Karma/Jasmine test infrastructure

---

## Shepherd.js

### Shepherd.js beforeShowPromise for Async Step Preparation

**Date Added**: 2026-01-13
**Component Version**: shepherd.js 14.5.1
**Researched By**: specs/102-tour-team-dialog

**Summary**: Use `beforeShowPromise` step option to execute async operations (navigation, dialog opening, DOM waits) before step displays. Combine with `attachTo` using `data-tour` attributes for stable element targeting.

**Key Findings**:
- Return a Promise from `beforeShowPromise` callback - step waits for resolution
- Promise must resolve before step content appears
- Useful for: page navigation, modal opening, element appearance waits
- `attachTo: { element: '.selector', on: 'position' }` positions tooltip relative to element
- `when.show` callback executes after step is visible (for post-show actions)
- Tour events available: `start`, `active`, `cancel`, `complete`, `show`
- `extraHighlights: ['.selector1', '.selector2']` highlights multiple elements simultaneously

**Code Example**:
```typescript
tour.addStep({
  id: 'async-step',
  beforeShowPromise: async () => {
    await router.navigate(['/page']);
    await waitForElement('.target');
    await openDialog();
  },
  attachTo: { element: '[data-tour="field-name"]', on: 'right' },
  when: {
    show: () => window.scrollTo(0, 0)
  },
  buttons: [
    { text: 'Volgende', action() { return this.next(); } }
  ]
});
```

**Source URLs**:
- MCP context7: /shipshapecode/shepherd (topic: beforeShowPromise modal)
- MCP context7: /shipshapecode/shepherd (topic: attachTo step configuration)

**Applicability**: Any tour step requiring async pre-requisites (navigation, dialog, data loading), multi-element highlighting, programmatic step flow

---

## Spring Cloud Gateway

### Spring Cloud Gateway Server WebMVC — BFF Pattern with TokenRelay

**Date Added**: 2026-04-05
**Component Version**: Spring Cloud Gateway 4.3.x, Spring Boot 3.5.12, Spring Cloud 2024.0.x

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/140-portal-bff-auth

**Summary**: Spring Cloud Gateway Server WebMVC provides a servlet-based API gateway that can act as a BFF for SPAs. The `TokenRelay` filter forwards OAuth2 access tokens from the server-side session to downstream services. Combined with `spring-session-jdbc`, this enables persistent sessions in PostgreSQL without requiring Redis.

**Key Findings**:
- **WebMVC variant**: `spring-cloud-starter-gateway-mvc` — runs on Tomcat (servlet), compatible with `spring-session-jdbc`
- **WebFlux variant**: `spring-cloud-starter-gateway` — runs on Netty (reactive), requires `spring-session-data-redis` or `spring-session-r2dbc`
- `TokenRelay` filter extracts OAuth2 access token from `OAuth2AuthorizedClient` in the current session and adds `Authorization: Bearer` header
- Token refresh is automatic: when access token is expired, `TokenRelay` uses the refresh token to get a new one before proxying
- Route definition via `RouterFunction<ServerResponse>` API or YAML configuration
- CSRF protection: `CookieCsrfTokenRepository.withHttpOnlyFalse()` exposes CSRF token as readable cookie for SPAs
- Angular `HttpClient` automatically reads `XSRF-TOKEN` cookie and sends `X-XSRF-TOKEN` header
- Session cookie: configure via `server.servlet.session.cookie.*` properties (http-only, secure, same-site, max-age)
- `SameSite=Lax` required for magic link callback redirects (cross-site navigation from email → Keycloak → BFF)

**Source URLs**:
- MCP context7: /websites/spring_io_spring-cloud-gateway_reference_4_3 (topic: TokenRelay filter, WebMVC configuration)
- https://docs.spring.io/spring-cloud-gateway/reference/4.3/-SNAPSHOT/spring-cloud-gateway-server-webmvc/filters/tokenrelay

**Applicability**: Any Spring Boot BFF that needs to proxy API calls with OAuth2 tokens stored server-side, especially when PostgreSQL session storage is preferred over Redis

---

## Spring Session

### Spring Session JDBC — PostgreSQL Server-Side Session Storage

**Date Added**: 2026-04-05
**Component Version**: Spring Session 3.4.x, Spring Boot 3.5.12, PostgreSQL 15

_⚠ Re-verify under Spring Boot 4.0.6 / TimeFold 2.1.0 / Hibernate 7.x (stack upgrade post-research)._
**Researched By**: specs/140-portal-bff-auth

**Summary**: Spring Session JDBC stores HTTP sessions in a relational database using two tables (`SPRING_SESSION` and `SPRING_SESSION_ATTRIBUTES`). It integrates transparently with Spring Security and Spring Cloud Gateway's OAuth2 client to persist tokens across server restarts.

**Key Findings**:
- Two tables: `SPRING_SESSION` (session metadata, indexed by session_id and expiry_time) and `SPRING_SESSION_ATTRIBUTES` (serialized attributes including OAuth2AuthorizedClient)
- Auto-DDL via `spring.session.jdbc.initialize-schema=always` or manual Flyway migration
- Session timeout: `spring.session.timeout=30d` (or `server.servlet.session.timeout`)
- Cleanup: built-in scheduled task deletes expired sessions (`@EnableScheduling`)
- `PRINCIPAL_NAME` column indexed for user-based session lookup (logout all sessions)
- Works with `spring-boot-starter-oauth2-client` — `OAuth2AuthorizedClient` (containing access/refresh tokens) is stored as a session attribute
- For Flyway-managed schemas, use the DDL from Spring Session docs and disable auto-DDL

**Source URLs**:
- MCP context7: /websites/spring_io (topic: Spring Session JDBC PostgreSQL)
- https://docs.spring.io/spring-session/reference/configuration/jdbc.html

**Applicability**: Any Spring Boot application needing persistent server-side sessions with PostgreSQL, especially BFF patterns where OAuth2 tokens must survive server restarts

---

### Spring RestClient: distinguishing HTTP 404 from other failures

**Date Added**: 2026-06-06
**Component Version**: Spring Framework 7 / Spring Boot 4.0.6
**Researched By**: 183-portal-login-error-hardening

**Summary**: Spring's `RestClient` (default config, no custom `onStatus` handler) throws a `RestClientException` subclass for any 4xx/5xx from `.retrieve().body(...)`. To treat "resource/user not found" (404) as an expected control-flow signal while keeping every other failure on the loud error path, catch the concrete typed subclass `HttpClientErrorException.NotFound` BEFORE the broad `RestClientException`.

**Key Findings**:
- Default exception hierarchy from `.retrieve()`:
  - `RestClientException`
    - `RestClientResponseException` → `HttpStatusCodeException`
      - `HttpClientErrorException` (4xx) — has nested concrete subtypes incl. `HttpClientErrorException.NotFound` (404), `.Unauthorized` (401), `.Forbidden` (403), `.Conflict` (409), …
      - `HttpServerErrorException` (5xx)
    - `ResourceAccessException` (connect refused / read timeout / DNS — I/O, no HTTP status)
- **Catch ordering is load-bearing**: `NotFound extends HttpClientErrorException extends … extends RestClientException`, so `catch (HttpClientErrorException.NotFound)` MUST precede `catch (RestClientException)` (the compiler enforces this — a more-specific catch after a broader one is a compile error — but comment it so a future edit can't reorder).
- A `ResponseStatusException` thrown manually inside the same `try` is NOT a `RestClientException`, so it is not intercepted by either catch and propagates unchanged.
- Prefer the typed subclass over hand-inspecting `ex.getStatusCode().value() == 404` (Framework-First, Constitution XI).

**Code Example**:
```java
try {
  return restClient.post().uri("/realms/{realm}/magic-link", realm)
      .body(payload).retrieve().body(Map.class);
} catch (HttpClientErrorException.NotFound notFound) {
  // 404 = expected "not found"; translate to a control-flow signal, no ERROR log
  throw new MagicLinkUserNotFoundException("No user for " + email, notFound);
} catch (RestClientException exception) {
  // every other failure (5xx, timeout, connect-refused, malformed) stays loud
  logger.error("Call failed for {}: {}", email, exception.getMessage());
  throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR, "…", exception);
}
```

**Testing**: drive the real 404/5xx path in a unit test by binding `MockRestServiceServer.bindTo(RestClient.Builder)` and `.andRespond(withStatus(HttpStatus.NOT_FOUND))` / `withServerError()` — no live HTTP needed.

**Source URLs**:
- MCP context7: /websites/spring_io_spring-framework_reference_6_2 (RestClient "Error handling")
- Local source: `apps/backend/.../services/RefereeInviteService.java#generateMagicLink`

**Applicability**: Any Spring `RestClient`/`RestTemplate` caller that must treat 404 (or another specific status) as an expected outcome while keeping genuine infrastructure failures on the error path; per-caller error posture without pushing policy into the shared client bean.
