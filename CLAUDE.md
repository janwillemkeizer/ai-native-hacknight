# CLAUDE.md

> This is the real `CLAUDE.md` from the private referee-appointment project, included as a
> companion artifact for the talk. It's a curated slice: the `docs/reference/*` deep-dives and
> `ops/scripts/*` it originally pointed to are part of the private repo and are **not** shipped
> here, so those navigation pointers have been removed. The rules themselves are unchanged.

Guidance for Claude Code in this repository — a referee appointment system
(korfbal) with TimeFold constraint optimization, multi-tenant via Keycloak.

**Keep this file lean.** Durable knowledge lives in deep-dive reference docs with a pointer line
here; a CI check enforces a 220-line budget and verifies the factual claims below against source.

## North star

- For every decision, put yourself in the shoes of the application's user.
- "Done" means "done right," not "done fast." Every checklist item, review
  checkpoint, and verification step is mandatory — they exist because skipping
  them has shipped real bugs.

## Hard rules

Tiers: **[hook]** = runtime-enforced, **[check]** = build/CI-enforced, **[soft]** = read-and-follow.

- **[hook] Reviews:** every user-story phase in `tasks.md` ends with a `[Review]`
  task; all findings resolved (`[x]`/`[/]`) before it closes
- **[hook] Verification:** the agent IS the runtime — execute verification steps
  and capture evidence; "not practical locally" is banned
- **[hook] Nothing pre-existing is accepted:** every observed problem gets
  `Fix:` / `Filed:` / `Not-a-bug:` — "not my regression" is banned
- **[check] Zero lint tolerance:** PMD (`./mvnw verify`) and ESLint fail the build
  on any violation, including pre-existing ones
- **[check] CSS budgets:** 8 kB warning / 12 kB error per component — split the
  component, never raise the budget
- **[check] TS budgets:** 600-line ESLint `max-lines` error per source file in both
  frontends; legacy offenders frozen shrink-only — split the file, never raise the budget
- **[soft] Pattern accretion:** the 3rd instance of a pattern in one file is an
  extract-first refactor, not another copy — plans complete the Touched-File Health
  Audit; "mirror the existing pattern exactly" is banned at 2+ copies
- **[check] Flyway:** never modify an existing migration (CI-enforced); new file
  `V{n}__{description}.sql` in `apps/backend/src/main/resources/db/migration/`
- **[check] No `console.log`:** ESLint `no-console` in both frontends — use
  `DevLoggerService`
- **[soft] Multi-tenancy:** every entity extends `AbstractBaseEntity` (`@TenantId`);
  native SQL bypasses it — add tenant conditions manually
- **[soft] JPA:** no `JOIN FETCH` on multiple `@OneToMany` in one query; no
  repository calls in loops; `JOIN FETCH` what DTO mapping touches
- **[soft] Caching:** whenever data changes, verify every cache layer
  (`@Cacheable`, HTTP, browser, CDN) is invalidated
- **[soft] Production-first:** `docker-compose.prod.yml` is the source of truth for
  runtime topology
- **[soft] Angular:** generate with `npx ng g` (never hand-create); signals for
  state; all user-facing text in Dutch (nl-NL)
- **[soft] Java style:** `Optional` over null checks; no ternaries; descriptive
  lambda parameter names; MapStruct mappers use `@Mapper(config = MapStructConfig.class)`
  with `@BeanMapping(ignoreUnmappedSourceProperties = {...})`
- **[soft] Comments:** explain *why*, never *what*; no session-narration comments
- **[soft] Search & truth:** "all occurrences" means the entire repo; verify claims
  in source, not docs; a user-reported still-broken problem is ground truth
- **[soft] Framework patterns:** before writing code against a framework/library API
  (Angular signals/testing, RxJS, Spring, MapStruct, …) confirm the *current* idiom
  via a context7 search (`/websites/angular_dev` etc.) — never copy a pattern from the
  codebase or training memory as authoritative; in-repo examples go stale (e.g.
  deprecated `TestBed.flushEffects()` vs `tick()`). Codebase = how *this* repo does it;
  context7 = whether it's still right.
- **[soft] Spec work:** `/speckit.specify` runs an Explore subagent on the domain
  BEFORE writing. Drive EVERY phase by invoking the command skill (`/speckit.plan`,
  `/speckit.tasks`, `/speckit.implement`) — never hand-execute from skill text already
  in context; on `implement`, mirror `tasks.md` into the task tracker (`TaskCreate`)
- **[soft] Test/build output:** run slow suites (`ng test`, `./mvnw verify`) ONCE,
  `tee` the full output to a file, then grep the file — never re-run to re-filter,
  and never `tail -N` the run (the summary line gets buried)
- **[hook] Plans:** commit the plan before the first impl commit; every count/claim
  in a plan is a grep; flagged bugs get ONE disposition (never either/or); task
  close-out writes evidence + deviations back into the plan

## Stack & commands

Versions live in `apps/backend/pom.xml` and `apps/*/package.json`. Costly to guess
wrong: **Java 25, Spring Boot 4, Angular 21, TypeScript 6, PostgreSQL 15, Keycloak 26,
TimeFold 2.x**.

```bash
docker-compose up -d                                  # PostgreSQL + Keycloak (dev)
cd apps/backend && ./mvnw spring-boot:run             # backend :8081
cd apps/backend && ./mvnw test 2>&1 | tee /tmp/test.log | tail -30  # tests; full log in file
cd apps/backend && ./mvnw verify -Pspotbugs,coverage  # the gate CI runs; plain verify OMITS SpotBugs+coverage
cd apps/frontend && npx ng serve                      # coordinator app :4200
cd apps/frontend && npx ng lint && npm run typecheck && npx ng test --watch=false
cd apps/referee-portal && npx ng serve                # referee portal :4201
```

| Service | Port | | Service | Port |
|---|---|---|---|---|
| Frontend | 4200 | | PostgreSQL | 5432 |
| Backend | 8081 | | Keycloak | 8083 |
| Referee portal | 4201 | | Glowroot | 4000 |

<!-- Local dev test credentials and token/DB snippets redacted for the public companion repo. -->

Layout: `apps/{backend,frontend,referee-portal,portal-bff,shared-ts}`, `infra/`
(keycloak, nginx, certbot), `quality/` (PMD ruleset), `docs/`. CI: `.gitlab-ci.yml`
(test → security → build → package → deploy → maintenance).

## Domain rules (cheap to read, catastrophic to miss)

- Coordinators assign referees to **home games of non-externally-assigned teams
  only** — apply to every "open/assignable" count, list, or filter. External
  assignment does not apply to practice games.
- **Solver results live in the running browser tab**, not the database, until the
  coordinator clicks Opslaan. Verify a solve via backend `Solving started/ended:
  best score` log lines — never via `game.referee_id`. Solver state is
  per-browser-session: a fresh browser showing no assignments is expected, not a bug.
- Games project from `knkv_match` into `game`: a "missing" game is usually date
  drift — join on `knkv_match_id`, re-run the sync; never hand-UPDATE game dates.
  Sync runbook: activate the **`knkv-sync-tenant` skill**
- Tenant ↔ club is strictly 1:1; the `club` table is **global** (no `tenant_id`).
- **Portal auth is magic-link, never SSO** — no silent-check, no session iframes.
  Coordinator app: no client-side inactivity logout; Keycloak owns session lifetime
- TimeFold: planning entity `Game`, solution `Appointment`, config
  `apps/backend/src/main/resources/solverConfig.xml`
- Coordinator UI: hand-rolled components on Angular CDK + `@lucide/angular` icons +
  SCSS design tokens (`--fg-*`, `--size-*`, `--space-*`, `--brand-orange`).
  **No Angular Material** (ESLint blocks the import).

---

> In the source project, this file ends with a "Read when relevant" table of deep-dive pointers
> (`docs/reference/*`), an ops-scripts index, and a live "active feature plan" pointer. Those targets
> live in the private repo and are not shipped here, so that trailing section is omitted.
