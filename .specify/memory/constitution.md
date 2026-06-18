<!--
Sync Impact Report - Version 3.5.0
────────────────────────────────────────────────────────────
Version Change: 3.4.0 → 3.5.0 (SonarQube removed from Principle XII - MINOR)

Principles Added: None

Principles Modified:
  ~ XII. Code Quality Discipline - Backend SonarQube clause removed entirely;
    ESLint stays as the frontend gate; backend code quality is now solely
    enforced via PMD as already mandated by Principle XV (Backend Verification
    Discipline) through `./mvnw verify`.

Sections Removed:
  - "#### Backend Code Quality (SonarQube)" subsection (entire ~60-line block
    covering Prerequisites, Mandatory Workflow, MCP tools, severity table,
    detection categories)
  - SonarQube line from "Application During Implementation"
  - SonarQube quality-gate line from "CI/CD Behavior"
  - SonarQube cross-reference from "Cross-References"
  - SonarQube clause from "Exceptions"

Sections Modified:
  ~ Principle XII intro — no longer mentions backend SonarQube; now references
    PMD via Principle XV for backend code quality
  ~ Exceptions — simplified to "None for ESLint." (was "None for ESLint.
    SonarQube MINOR/INFO issues may be deferred ...")

Template Updates Required:
  ✅ plan-template.md - No changes needed (no SonarQube references)
  ✅ tasks-template.md - No changes needed
  ✅ spec-template.md - No changes needed
  ✅ checklist-template.md - No changes needed
  ✅ agent-file-template.md - No changes needed

Rationale: MINOR bump — removes a mandated practice without restructuring
principles. The project does not use SonarQube; backend code quality is
already comprehensively gated by PMD via `./mvnw verify` (Principle XV) which
catches the same classes of issues SonarQube was nominally responsible for
(bugs, code smells, design problems, security patterns). Removing SonarQube
from the constitution stops generating obsolete tasks for every feature.

Follow-up TODOs:
  - Future cleanup: remove SonarQube container from any docker-compose.yml
    file that still references it (if any), and remove the SonarQube MCP entry
    from any .mcp.json files. Not in scope of this constitutional amendment.
────────────────────────────────────────────────────────────

Previous Version: 3.4.0
────────────────────────────────────────────────────────────
Version Change: 3.3.0 → 3.4.0 (Call-site impact analysis added - MINOR)

Principles Added: None (guidance added to templates, not a numbered principle)

Principles Modified: None

Sections Modified: None in constitution itself

Template Updates Required:
  ✅ plan-template.md - UPDATED: Added "Call-Site Impact Analysis" section between Phase 0 and Phase 1
  ✅ tasks-template.md - UPDATED: Added call-site coverage rule requiring tasks for every inventory row

Rationale: MINOR bump - Features 136 (async emails) and 137 (portal API caching) both had
bugs from missed call sites. 136 missed a caller when changing method signatures. 137 had
7 missed call sites: missing cache invalidation, stale signals, changed method semantics.
Plans described features at the service level but bugs lived at the call-site level. The new
"Call-Site Impact Analysis" section in plan-template.md requires an exhaustive inventory of
every affected caller, every migrated signal, and every changed method semantic BEFORE tasks
are generated. Applies to ANY feature that modifies existing code behavior, not just caching.
The tasks-template.md now requires 100% coverage of inventory rows when generating tasks.

Follow-up TODOs: None
────────────────────────────────────────────────────────────

Previous Version: 3.3.0
────────────────────────────────────────────────────────────
Version Change: 3.2.0 → 3.3.0 (PMD fix-all rule added - MINOR)

Principles Added: None

Principles Modified:
  ~ XV. Backend Verification Discipline - PMD violations must be fixed even if pre-existing

Sections Modified:
  ~ PMD Violations - Added explicit rule: never dismiss violations as "pre-existing"
  ~ Exceptions - Added "pre-existing violations" to the no-exceptions list

Template Updates Required:
  ✅ tasks-template.md - No changes needed (verification already referenced)
  ✅ plan-template.md - No changes needed
  ✅ spec-template.md - No changes needed
  ✅ checklist-template.md - No changes needed
  ✅ agent-file-template.md - No changes needed

Rationale: MINOR bump - Reinforces zero-tolerance PMD policy. When ./mvnw verify reports
violations, all must be fixed regardless of origin. Prevents agents from skipping violations
by claiming they are "pre-existing" or "not introduced by this change."

Follow-up TODOs: None
────────────────────────────────────────────────────────────

Previous Version: 3.2.0
────────────────────────────────────────────────────────────
Version Change: 3.1.0 → 3.2.0 (E2E tests made optional - MINOR)

Principles Added: None

Principles Modified:
  ~ V. Testing Discipline - E2E tests changed from MANDATORY to OPTIONAL

Sections Modified:
  ~ E2E Testing Philosophy - Changed from "Each feature MUST have" to "E2E tests are optional"
  ~ Added "When to Include E2E Tests" guidance
  ~ Added "When to Skip E2E Tests" guidance
  ~ Added "Mandatory Execution" section - E2E tests MUST be run, not just written
  ~ Quality Gates - Updated to say "if applicable" and "if defined in spec.md"

Template Updates Required:
  ✅ spec-template.md - UPDATED: SPOF section marked as optional with DELETE instructions
  ✅ tasks-template.md - UPDATED: Phase N-1 marked as optional, added mandatory "Run E2E test" task
  ✅ plan-template.md - No changes needed
  ✅ checklist-template.md - No changes needed
  ✅ agent-file-template.md - No changes needed

Rationale: MINOR bump - E2E tests are expensive to write and maintain. Most features are
adequately covered by unit tests. This change makes E2E tests opt-in rather than mandatory,
reducing overhead for backend-only features and simple UI changes. When a spec does NOT
include a SPOF section, no E2E test will be generated in tasks.md.

Follow-up TODOs: None
────────────────────────────────────────────────────────────

Previous Version: 3.1.0 (2025-12-18)
────────────────────────────────────────────────────────────
Version Change: 3.0.0 → 3.1.0 (New principle added - MINOR)

Principles Added:
  + XVII. Explore Tool Discipline - MUST use Explore tool during /speckit.specify and /speckit.plan phases

Principles Modified: None

Sections Added:
  + Explore Tool Discipline principle with:
    * Mandatory use of Task tool with subagent_type=Explore during specification and planning
    * Rationale for codebase exploration before design decisions
    * When to use Explore tool (file discovery, pattern analysis, existing implementations)
    * Integration with existing Framework Research (IX) and Research Library (XIII) principles
    * Examples of effective exploration queries

Sections Removed: None

Template Updates Required:
  ✅ plan-template.md - UPDATE RECOMMENDED: Add Explore tool requirement to Phase 0
  ✅ spec-template.md - No changes needed (Explore tool applies to workflow, not template)
  ✅ tasks-template.md - No changes needed
  ✅ checklist-template.md - No changes needed
  ✅ agent-file-template.md - No changes needed

Rationale: MINOR bump - This adds a new principle (XVII) that mandates using the Explore
tool during /speckit.specify and /speckit.plan phases. The change is additive and does not
modify existing principles or break current workflows. The Explore tool provides efficient
codebase exploration that informs better specifications and implementation plans.

Follow-up TODOs:
  - Consider adding Explore tool checkpoint to plan-template.md Phase 0 Research section
────────────────────────────────────────────────────────────

Previous Version: 3.0.0 (2025-12-18)
────────────────────────────────────────────────────────────
Version Change: 2.9.0 → 3.0.0 (Breaking change - MAJOR)

Principles Removed:
  - XIV. Parallel Task Execution - Removed entirely

Principles Modified:
  - Remaining principles XIV, XV, XVI, XVII renumbered to XIII, XIV, XV, XVI

Sections Removed:
  - Parallel Task Execution principle (entire section)
  - All references to [P] marker convention
  - Parallel execution rules and agent behavior requirements
  - Parallel opportunities sections in dependencies

Template Updates Required:
  ✅ tasks-template.md - UPDATED: Removed [P] marker format and parallel references
  ✅ plan-template.md - No changes needed (no [P] references)
  ✅ spec-template.md - No changes needed (no parallel references)
  ✅ checklist-template.md - No changes needed
  ✅ agent-file-template.md - No changes needed

Rationale: MAJOR bump - This removes an entire principle (XIV) and the [P] marker
convention from the task workflow. This is a breaking change because:
  1. Existing tasks.md files with [P] markers become non-standard
  2. Agent behavior expectations change (no parallel execution prompts)
  3. Task template format changes (no [P] in format specification)
  4. Dependencies section changes (no parallel opportunities)

Follow-up TODOs:
  - Review existing tasks.md files and remove [P] markers if desired
────────────────────────────────────────────────────────────

Previous Version: 2.9.0 (2025-12-18)
────────────────────────────────────────────────────────────
Version Change: 2.8.0 → 2.9.0 (New principle added - MINOR)

Principles Added:
  + XVII. Backend Logic Discipline - Heavy logic MUST be on backend, frontend is for display only

Principles Modified: None

Sections Added:
  + Backend Logic Discipline principle with:
    * Mandatory placement of business logic, calculations, and data processing on backend
    * Frontend responsibility limited to UI rendering, user interaction, and data display
    * Clear separation of concerns between presentation and business logic
    * Examples of what belongs where
    * Integration with existing KISS and Framework-First principles

Sections Removed: None

Rationale: MINOR bump - This adds a new principle (XVII) that mandates backend
responsibility for all heavy logic, calculations, and data processing. The frontend
should be a thin presentation layer focused on displaying data and capturing user
input. This architectural principle ensures maintainability, testability, and
security by keeping business logic centralized in the backend where it can be
properly validated, logged, and secured. The change is additive and does not
modify existing principles or break current workflows.

Template Consistency Status:
  ✅ plan-template.md - No changes needed (principle applies during implementation)
  ✅ spec-template.md - No changes needed
  ✅ tasks-template.md - No changes needed (backend tasks naturally include logic)
  ✅ checklist-template.md - No changes needed
  ✅ agent-file-template.md - No changes needed

Follow-up TODOs: None
────────────────────────────────────────────────────────────
-->

# Scheidsrechtersaanstellingen Constitution

## Core Principles

### I. Simplicity First (KISS)

All development MUST follow the KISS principle (Keep It Simple, Stupid). Every feature starts with the simplest viable
implementation. Complexity MUST be justified in the implementation plan's "Complexity Tracking" section before being
accepted.

**Rationale**: This referee appointment system must remain maintainable by a small team. Overengineering increases
technical debt, reduces iteration speed, and makes the codebase harder to understand. Simple solutions are easier to
test, debug, and extend.

**Application**:

- Always prefer editing existing components over creating new ones
- Reuse existing services, utilities, and UI components
- Question the need for new abstractions (repositories, factories, facades)
- Default to direct implementations unless patterns solve proven problems
- Leverage framework-provided functionality before building custom solutions (see Principle XI)

---

#### Minimal Code Philosophy

Write as little code as possible to achieve the desired outcome. Every line of code is a liability—it must be read,
understood, tested, and maintained. Less code means fewer bugs, faster reviews, and easier refactoring.

**Mandatory Practices**:

- MUST delete unused code, comments, and dead branches immediately
- MUST prefer concise expressions over verbose multi-line alternatives when readability is preserved
- MUST use language/framework features that reduce boilerplate (e.g., Java records, TypeScript destructuring, Angular
  signals)
- MUST NOT add code "just in case"—implement only what is needed now
- MUST NOT duplicate logic that can be extracted to a shared utility or service

**Comment Discipline**:

The minimal code principle applies equally to comments. Comments are code—they must be read, understood, and maintained.
Think hard before writing a comment: it is only needed when the intent is NOT understandable from the context.

- MUST NOT write comments that restate what the code already says (e.g., `// increment counter` before `counter++`)
- MUST prefer self-documenting code: clear method names, descriptive variable names, and well-structured logic
- MUST write comments ONLY when:
  - The "why" is not obvious from the code (business rule rationale, workaround explanation)
  - Complex algorithms require high-level explanation
  - Non-obvious side effects or dependencies exist
  - External constraints force unusual patterns (with link to documentation/issue)
- MUST NOT add TODO comments without an associated issue tracker reference
- MUST keep comments accurate—outdated comments are worse than no comments

**Comment Examples**:

```java
// WRONG: Obvious comment that adds no value
// Get the user's name
String name = user.getName();

// WRONG: Comment restates the code
// Loop through all referees
for (Referee referee : referees) { ... }

// CORRECT: Explains non-obvious business rule
// Referees with PLAYER relation to a team cannot officiate that team's games (conflict of interest)
if (referee.hasRelation(team, RelationType.PLAYER)) {
    return false;
}

// CORRECT: Explains workaround with reference
// TimeFold requires non-null planning variables; use sentinel value per docs.timefold.ai/constraints
game.setReferee(UNASSIGNED_REFEREE);
```

**Examples**:

```typescript
// WRONG: Verbose and redundant
let result: string;
if (condition === true) {
  result = 'yes';
} else {
  result = 'no';
}
return result;

// CORRECT: Minimal and clear
return condition ? 'yes' : 'no';
```

```java
// WRONG: Unnecessary class for simple data
public class PersonDTO {
  private String name;
  private int age;
  // getters, setters, equals, hashCode, toString...
}

// CORRECT: Use Java record
public record PersonDTO(String name, int age) {}
```

---

#### Think Before Writing

MUST reason about the implementation approach BEFORE writing code. Rushing to code often leads to rewrites, bugs, and
suboptimal solutions. Thinking first saves time overall.

**Mandatory Practices**:

- MUST understand the requirement fully before implementing—ask clarifying questions if unclear
- MUST consider at least two approaches before choosing one
- MUST identify edge cases and error conditions during design, not during testing
- MUST verify the approach aligns with existing patterns in the codebase
- SHOULD sketch complex logic (pseudocode, diagram, or mental model) before coding

**Questions to Answer Before Writing Code**:

1. What is the simplest solution that works?
2. Does similar functionality already exist that can be reused or extended?
3. What are the failure modes and how will they be handled?
4. Will this code be easy to modify when requirements change?
5. Can this be achieved with less code using framework features?

---

#### Modern Syntax Requirements

MUST use clean, idiomatic, and modern syntax for every language used in the project. Outdated patterns increase
cognitive load, reduce maintainability, and miss performance optimizations built into modern language features.

**Language-Specific Requirements**:

**TypeScript/Angular (Frontend)**:
- MUST use `const` and `let`, never `var`
- MUST use arrow functions for callbacks and short functions
- MUST use template literals instead of string concatenation
- MUST use optional chaining (`?.`) and nullish coalescing (`??`)
- MUST use `async`/`await` instead of `.then()` chains where applicable
- MUST use modern Angular patterns: signals, standalone components, functional guards/interceptors
- MUST use destructuring for object/array access when it improves clarity

**Java (Backend)**:
- MUST use records for immutable data transfer objects
- MUST use `var` for local variables when type is obvious from context
- MUST use Stream API for collection transformations instead of manual loops
- MUST use `Optional` for nullable return values instead of null checks
- MUST use text blocks (`"""`) for multi-line strings
- MUST use pattern matching where applicable (instanceof, switch expressions)

**Examples**:

```typescript
// WRONG: Outdated TypeScript
var self = this;
function handleClick() {
  var name = user && user.profile && user.profile.name || 'Unknown';
  return 'Hello, ' + name + '!';
}

// CORRECT: Modern TypeScript
const handleClick = () => {
  const name = user?.profile?.name ?? 'Unknown';
  return `Hello, ${name}!`;
};
```

```java
// WRONG: Outdated Java
List<String> names = new ArrayList<>();
for (Person p : people) {
  if (p.getAge() > 18) {
    names.add(p.getName());
  }
}

// CORRECT: Modern Java
var names = people.stream()
    .filter(p -> p.age() > 18)
    .map(Person::name)
    .toList();
```

**Cross-References**:
- See Principle XI (Framework-First Development) for using framework features over custom code
- See Principle XII (Code Quality Discipline) for automated enforcement of code style

### II. Multi-Tenancy Isolation

ALL domain entities MUST extend `AbstractBaseEntity` to ensure tenant isolation via `@TenantId` annotation. Every
database query, service method, and API endpoint MUST respect tenant boundaries without exception.

**Rationale**: This application serves multiple referee organizations (tenants) with strict data isolation requirements.
A single multi-tenancy violation could expose confidential referee assignments, availability, or team relations across
organizations—a catastrophic security and compliance failure.

**Application**:

- Never bypass `@TenantId` filtering in JPQL or native SQL queries
- Manually add tenant conditions to all native SQL queries
- Verify tenant context exists before persisting or querying entities
- Test cross-tenant isolation for all new features touching domain entities

### III. JPA Best Practices

JPA entity lifecycle management MUST follow documented best practices to prevent `TransientObjectException` and optimize
performance. See `CLAUDE.md` JPA/Hibernate Best Practices section for detailed guidance.

**Mandatory Practices**:

- Use synchronization helper methods (e.g., `addRelation()`, `removeRelation()`) for all bidirectional relationships
- Replace transient entity references with managed instances fetched from repositories
- Never call `save()` on managed entities—let dirty checking handle updates
- Use remove-update-add merge strategy for collections (never clear-and-add)
- Batch operations in `@Transactional` contexts to minimize flushes

**Query Performance Rules** (see Research Library: "JPA Query Performance Anti-Patterns"):

- Never `LEFT JOIN FETCH` multiple `@OneToMany` collections in one query — use separate queries within the same `@Transactional` to avoid cartesian products
- Never call repository queries inside loops — batch-load with `findByXxxIn()` and look up in a `Map`
- When mapping entities to DTOs, eagerly `JOIN FETCH` all associations that will be accessed — do not rely on lazy loading during mapping

**Rationale**: Improper entity management causes runtime failures, unnecessary database operations, and data integrity
issues. Query anti-patterns (cartesian products, N+1, lazy loading in mapping) cause measurable latency regressions
in production as identified via Glowroot APM analysis.

### IV. Application Design System Consistency

Frontend UI MUST follow the design system already used by the affected surface. The coordinator frontend uses
hand-rolled Angular components on CDK primitives, `@lucide/angular` icons, and scoped SCSS design tokens.

**Rationale**: Consistency improves user experience and keeps the application maintainable. Mixing component systems
without an explicit scope decision creates fragmented UX, duplicate styling rules, larger bundles, and harder
accessibility review.

**Application**:

- Use existing hand-rolled UI components, Angular CDK primitives, lucide icons, and project design tokens on the
  coordinator frontend
- Do not introduce a separate component library unless the feature scope explicitly approves it
- Prefer existing shared UI components and tokens before creating a new component
- Document unavoidable deviations from the affected surface's design system with justification

### V. Testing Discipline

All features MUST include appropriate test coverage based on feature requirements. Test types include unit tests (
Jasmine/Karma for Angular, JUnit for Spring Boot), integration tests (API endpoints, service interactions), and E2E
tests (Playwright).

**Unit Tests Are MANDATORY**:

All features MUST include unit tests for both backend and frontend code:

- **Backend**: JUnit tests for services, controllers, and business logic
- **Frontend**: Jasmine/Karma tests for components, services, and utilities

Unit tests are NOT optional. Every feature implementation MUST include corresponding unit tests that verify the
implemented functionality works correctly.

**Additional Test Requirements**:

- Modifying existing code with test coverage (MUST maintain or improve coverage)
- Critical user journeys (authentication, data persistence, solver operations)
- Contract changes (API endpoints, service interfaces, shared schemas)

**E2E Testing Philosophy: Optional, One Simple Test Per Feature**:

E2E tests are **optional** and should only be included when explicitly needed. When a feature DOES include E2E testing,
it should have exactly **1 simple E2E test** that covers the **Single Point of Failure (SPOF)**—the critical path where,
if it breaks, the entire feature is unusable.

**When to Include E2E Tests**:

- The feature has a critical user-facing workflow that MUST work
- Unit and integration tests cannot adequately cover the critical path
- The feature involves complex UI interactions that are hard to test otherwise

**When to Skip E2E Tests**:

- Backend-only features (API endpoints, services, data processing)
- Simple UI changes adequately covered by unit tests
- Features where the SPOF is already covered by existing E2E tests
- Configuration or settings changes without complex user workflows

**What is the Single Point of Failure (SPOF)?**

The SPOF is the one workflow that, if broken, makes the feature worthless. It's the "happy path" that most users
follow most of the time. Examples:

- **Login feature**: User can enter credentials and access the dashboard
- **Referee list view toggle**: User can switch between card and list views
- **Game time edit**: User can open dialog, change time, and see updated time in table
- **Team categorization**: User can assign a category to a team and see it displayed

**SPOF Identification Guidelines**:

1. Ask: "What is the ONE thing this feature MUST do to be useful?"
2. Ask: "If this breaks, is the entire feature broken?"
3. Focus on the primary user journey, not edge cases
4. Ignore error handling, validation, and secondary paths—unit tests cover those

**E2E Test Structure (Playwright Best Practices)**:

```typescript
import { test, expect } from '@playwright/test';

test.describe('Feature Name', () => {
  /**
   * SPOF Test: The single critical path that must work
   * If this test fails, the feature is broken.
   */
  test('should [primary user action] and [expected outcome]', async ({ page }) => {
    // 1. Navigate to the feature
    await page.goto('/feature-path');

    // 2. Perform the critical user action
    await page.getByRole('button', { name: 'Primary Action' }).click();

    // 3. Verify the expected outcome (user-visible behavior)
    await expect(page.getByText('Expected Result')).toBeVisible();
  });
});
```

**Best Practices for E2E Tests (from Playwright documentation)**:

- **Test user-visible behavior**: Verify what users see, not implementation details
- **Use resilient locators**: Prefer `getByRole()`, `getByText()`, `getByLabel()` over CSS selectors
- **Use web-first assertions**: Use `await expect(locator).toBeVisible()` not `expect(await locator.isVisible()).toBe(true)`
- **Keep tests isolated**: Each test should be independent and not rely on other tests
- **Avoid testing third-party dependencies**: Mock external APIs, don't test Keycloak login flow repeatedly

**E2E Test Execution**:

- Command: `npm run e2e:local` (development) or `npm run e2e:prod` (production read-only)
- Configuration: `frontend/playwright.config.ts`
- All E2E tests MUST pass at 100% rate (see Principle X)

**What NOT to Test with E2E**:

- Edge cases and error handling (use unit tests)
- Form validation (use unit tests)
- Multiple variations of the same flow (test one, unit test others)
- Third-party integrations (mock them)

**Rationale**: E2E tests are slow, brittle, and expensive to maintain. One focused test per feature catches the most
critical regressions with minimal maintenance burden. Unit tests cover the breadth; E2E tests cover the depth of the
critical path only.

**Mandatory Execution**: When E2E tests are included in a feature:

1. The test MUST be written (implement the test file)
2. The test MUST be executed (`npm run e2e:local -- --grep "[feature-name]"`)
3. The test MUST pass at 100% rate before the feature is complete

Creating an E2E test without running it is NOT acceptable. The feature is incomplete until the E2E test passes.

### VI. Feature-Driven Development

Features MUST be decomposed into prioritized, independently testable user stories (P1, P2, P3...). Each story delivers
standalone value and can be implemented, tested, and deployed independently.

**Rationale**: Independent user stories enable incremental delivery, reduce integration
risk, and provide clear progress milestones. If a user story cannot be tested independently, it is not properly scoped.

**Application**:

- Specifications MUST define user stories with priority levels (P1 highest priority)
- Each story MUST include "Independent Test" description showing standalone value
- Tasks MUST be organized by user story to enable independent implementation
- P1 stories represent the Minimum Viable Product (MVP) that can be deployed alone

### VII. Performance & Scale Awareness

All features MUST define performance requirements and scale constraints in a dedicated performance section (separate
from Success Criteria). Performance degradation is a bug and MUST be addressed before feature completion.

**Rationale**: The application handles time-sensitive referee appointments with constraint solving operations. Poor
performance impacts user productivity, solver accuracy, and system reliability at scale.

**Where to Document Performance Requirements**:

- **NOT in Success Criteria**: Performance metrics (load times, response times, error rates) do not belong in Success
  Criteria since they are not directly verifiable through code implementation and unit testing
- **IN separate section**: Document performance requirements in spec.md under "Performance Requirements" or "Non-
  Functional Requirements"
- **IN plan.md**: Document performance considerations, optimization strategies, and monitoring approach

**Application**:

- Define response time requirements (e.g., <1s view toggle, <200ms p95 API) in separate performance section
- Specify scale limits (e.g., 40 referees per club, 1000 games per season) in non-functional requirements
- Monitor solver performance with Glowroot APM for optimization decisions
- Test features at documented scale limits before marking complete
- Verify performance requirements during code review and QA testing

**Examples**:

```markdown
## Performance Requirements *(if applicable)*

- PR-001: Team list view MUST render within 2 seconds for lists containing up to 100 teams
- PR-002: Category assignment operations MUST complete within 500ms for typical team data
- PR-003: System MUST handle concurrent category updates from up to 10 users without data corruption
```

### VIII. Dutch Language Requirement

All user-facing content in the frontend application MUST be in Dutch. This includes UI labels, buttons, form fields,
error messages, tooltips, notifications, and help text.

**Rationale**: The application serves Dutch referee organizations and their members. Using Dutch ensures the application
is accessible and usable for the target audience without language barriers. Consistency in language improves user
comprehension and reduces support burden.

**Application**:

- All Angular component templates MUST use Dutch text for UI elements
- Error messages and validation feedback MUST be in Dutch
- Date and number formatting MUST follow Dutch locale conventions (nl-NL)
- User-facing documentation and help content MUST be in Dutch
- API error messages returned to frontend MUST be in Dutch or translated by frontend
- Consider using i18n framework (e.g., Angular i18n, ngx-translate) if multi-language support needed in future

**Out of Scope**:

- Backend API contracts, code comments, and developer documentation (can be English)
- Log messages and internal system diagnostics (can be English)
- Database schema and entity names (can be English)

### IX. Framework Research Best Practices

When researching framework usage, API documentation, or best practices during feature planning and implementation, MUST
use context7 to access up-to-date official documentation and community resources.
Additionally, MUST inspect locally cloned framework source code when documentation is insufficient or ambiguous.

**Rationale**: Framework APIs, best practices, and recommended patterns evolve rapidly. Using authoritative,
version-specific documentation reduces implementation errors, ensures compatibility, and leverages framework-specific
optimizations. Outdated or incorrect assumptions about framework capabilities lead to bugs, security vulnerabilities,
and maintenance burden. Source code inspection provides definitive answers when documentation is unclear.

**Application**:

- MUST use `context7` tools to research framework usage during `/speckit.plan` Phase 0 (Research)
- MUST verify API compatibility for the specific framework version used in the project (e.g., Angular 20, Spring Boot
  3.x)
- MUST consult official documentation for best practices (e.g., Angular CDK overlays, Keycloak integration, TimeFold
  solver configuration)
- MUST validate deprecated API usage and migration paths when upgrading framework versions
- Prefer official framework documentation over blog posts or Stack Overflow for architectural decisions
- Document framework-specific patterns discovered during research in `plan.md` or `CLAUDE.md` for team reference
- Research MUST include investigating built-in framework features before implementing custom solutions (see Principle
  XI)

**Examples**:

- Researching Angular 20 router guards → Use `context7` to access official Angular documentation
- Understanding Keycloak token refresh flows → Use `context7` to find Keycloak OAuth2 documentation
- Learning TimeFold solver constraint syntax → Use `context7` to access TimeFold documentation
- Verifying Angular CDK overlay APIs → Use `context7` to access Angular documentation

---

#### Local Source Code Inspection

For features involving **Keycloak** or **TimeFold Solver**, local source code inspection is **MANDATORY** - even if MCP
documentation tools provide results. The cloned repositories contain implementation details, edge cases, and patterns
that documentation alone cannot capture. This project maintains cloned repositories for these key frameworks at the
project root.

**Cloned Framework Repositories**:

| Repository | Location | Project Dependency | Version Source |
|------------|----------|-------------------|----------------|
| Keycloak | `keycloak/` | keycloak-js ~26.2.1 | `frontend/package.json` |
| TimeFold Solver | `timefold-solver/` | timefold-solver 2.1.0 | `pom.xml` |

**Version Alignment Requirement**:

Before inspecting source code, MUST checkout the tag matching the project's dependency version:

```bash
# Check current project versions
grep 'keycloak-js' frontend/package.json  # e.g., ~26.2.1
grep 'version.ai.timefold.solver' pom.xml  # e.g., 2.1.0

# Checkout matching versions in cloned repos
cd keycloak && git checkout 26.2.1
cd timefold-solver && git checkout v2.1.0
```

**When to Inspect Source Code**:

- **ALWAYS** when the feature involves Keycloak authentication, tokens, or session handling
- **ALWAYS** when the feature involves TimeFold solver constraints, planning entities, or optimization
- Documentation is ambiguous about specific behavior or edge cases
- Need to understand internal implementation details (e.g., token refresh mechanism, solver algorithm)
- Debugging integration issues where documentation doesn't explain observed behavior
- Verifying configuration options and their defaults
- Understanding extension points and customization possibilities

**What to Look For**:

- **Keycloak**: Authentication flows, token handling, adapter configuration, event handling
- **TimeFold**: Constraint definition syntax, planning entity behavior, solver configuration, move selectors

**Source Inspection Workflow**:

1. Consult context7 for official documentation
2. **For Keycloak/TimeFold features**: ALWAYS explore the local cloned repository using the Explore agent
   - Use Task tool with `subagent_type=Explore` to search the cloned repos
   - This is MANDATORY regardless of MCP documentation results
3. Verify repo is at correct version tag (see Version Alignment above)
4. Read source code to understand implementation details
5. Document findings in `research.md` with file paths and version tag

**Examples**:

- Understanding Keycloak token refresh internals → Inspect `keycloak/js/libs/keycloak-js/src/keycloak.ts`
- Understanding TimeFold constraint weights → Inspect `timefold-solver/core/src/.../ConstraintWeightOverrides.java`
- Debugging solver behavior → Inspect relevant solver phase implementations in `timefold-solver/`

**Documentation Requirements**:

When using source code inspection, document in `research.md`:

```markdown
### Source Code Inspection: [Topic]

**Repository**: keycloak / timefold-solver
**Version Tag**: [e.g., 26.2.1 / v1.28.0]
**Files Inspected**:
- `[relative/path/to/file.ts]`: [what was learned]
- `[relative/path/to/file.java]`: [what was learned]

**Findings**: [Summary of what was discovered]
```

**Cross-References**:

- See Principle XIII (Research Library Discipline) for persisting source code inspection findings

### X. Test Quality

All tests (unit and E2E) MUST achieve a 100% pass rate before any feature is considered complete. Partial test success
is not acceptable in any situation. Tests MUST be based on production code behavior and specification requirements, not
vice versa.

**Rationale**: Failing tests indicate either buggy production code or incorrect test assumptions. Both scenarios require
immediate resolution. Accepting partial test success creates technical debt, masks regressions, and erodes confidence in
the test suite. A 100% pass rate ensures the codebase remains stable, deployable, and maintainable.

**Application**:

- All unit tests (Jasmine/Karma for Angular, JUnit for Spring Boot) MUST pass before marking tasks complete
- The single E2E test per feature (see Principle V) MUST pass at 100% rate
- If production code has bugs revealed by tests, fix the production code (not the tests)
- If tests have incorrect assumptions, update tests to match production code behavior and spec requirements
- Never skip, disable, or comment out failing tests—fix the root cause
- CI/CD pipelines MUST enforce 100% test pass rate as a quality gate
- Features with any failing tests MUST NOT be merged or deployed

**Test Pass Rate During Development**:

- Tests written for a task MUST pass before marking that task as completed in `tasks.md`
- If tests reveal bugs in production code, STOP and fix the production code immediately (do not proceed to next task)
- Do not accumulate test debt by moving forward with failing tests
- Test failures are blocking issues that must be resolved before continuing implementation
- Multiple background test processes may indicate stale tests—clean up before starting new test runs

**When to Fix Production Code vs Tests**:

- Production code violates specification requirements → Fix production code
- Production code uses deprecated or incorrect framework APIs → Fix production code
- Tests make incorrect assumptions about behavior → Fix tests to match spec and production code
- Tests fail due to environmental issues (mocking, async timing) → Fix test infrastructure
- E2E test fails due to incorrect selectors or timing issues → Fix E2E test code
- E2E test fails due to production code bugs → Fix production code (this is the SPOF—it must work)

**Exceptions**: None. 100% pass rate is non-negotiable for all test types.

### XI. Framework-First Development

Before implementing custom functionality, MUST research whether the required capability already exists in the project's
frameworks and libraries. Custom code is only permitted when framework-provided solutions are unavailable, insufficient,
or demonstrably inappropriate for the use case.

**Rationale**: Modern frameworks (Angular, Spring Boot, Keycloak, etc.) provide extensive built-in functionality for
common requirements. Reinventing these capabilities wastes development time, introduces bugs, creates maintenance
burden, and misses framework-specific optimizations and best practices. Leveraging framework features ensures
compatibility, security, performance, and long-term maintainability.

**Mandatory Research During Planning**:

- MUST investigate framework capabilities in `/speckit.plan` Phase 0 (Research) before designing custom solutions
- MUST document framework features found and justify any decision to implement custom alternatives
- MUST check framework documentation for configuration options, extension points, and recommended patterns
- MUST verify framework version compatibility and deprecated API usage

**Application Examples**:

- **Token Refresh**: Use keycloak-angular's `withAutoRefreshToken` feature instead of custom refresh service
- **Caching**: Use Spring Framework's `@Cacheable` annotations instead of manual cache implementations
- **HTTP Interceptors**: Use Angular's built-in `HttpInterceptorFn` instead of custom request wrappers
- **Validation**: Use Spring Validation (`@Valid`, `@NotNull`) or Angular Forms validators instead of manual checks
- **State Management**: Use Angular services with RxJS `BehaviorSubject` instead of custom state stores
- **Routing Guards**: Use Angular router guards (`CanActivate`, `CanDeactivate`) instead of custom navigation logic
- **Drag & Drop**: Use Angular CDK drag-drop utilities instead of custom drag implementations
- **Dialogs**: Use existing project dialog primitives built on Angular CDK instead of introducing another dialog system
- **Component Scaffolding**: Use Angular CLI (`ng generate component`, `ng generate service`) instead of manually
  creating files

**Angular CLI Usage Requirement**:

All new Angular artifacts (components, services, directives, pipes, guards, interceptors) MUST be created using Angular
CLI commands. Manual file creation is not permitted except for special cases documented in `plan.md`.

- Components: `ng generate component path/component-name` or `ng g c path/component-name`
- Services: `ng generate service path/service-name` or `ng g s path/service-name`
- Directives: `ng generate directive path/directive-name` or `ng g d path/directive-name`
- Pipes: `ng generate pipe path/pipe-name` or `ng g p path/pipe-name`
- Guards: `ng generate guard path/guard-name` or `ng g g path/guard-name`
- Interceptors: `ng generate interceptor path/interceptor-name` or `ng g interceptor path/interceptor-name`

**Rationale for Angular CLI**:

- Ensures consistent file structure and naming conventions
- Automatically generates proper TypeScript imports and module declarations
- Creates accompanying test spec files with correct setup
- Follows Angular style guide and best practices
- Prevents common mistakes (missing decorators, incorrect module registration)
- Maintains project configuration in `angular.json`

**When Custom Code is Acceptable**:

- Framework feature does not exist for the specific requirement
- Framework feature exists but has documented limitations that prevent its use for the use case
- Framework feature requires configuration or extension (not replacement)
- Domain-specific business logic that frameworks cannot provide (e.g., TimeFold solver constraints, referee assignment
  rules)

**Framework Feature Evaluation Process**:

When a framework feature exists for a requirement, you MUST:

1. **Attempt the framework solution first**: Implement using the framework feature as documented
2. **Document evaluation in `research.md`**: Record what was tested, how it behaved, and what limitations were found
3. **Justify custom approach in `plan.md`**: If framework feature is insufficient, explain why with specific evidence
4. **Seek approval if ambiguous**: If framework feature partially works, clarify with stakeholders whether to extend it
   or replace it

**Justification Requirements**:

- Document in `plan.md` why framework solution was insufficient
- Include links to framework documentation showing investigated alternatives
- Explain specific limitations or incompatibilities that prevent framework usage
- Provide evidence from evaluation attempt (error messages, behavior logs, configuration attempts)
- Propose future migration path if framework adds capability in later versions

**Cross-References**:

- See Principle I (Simplicity First) for general complexity avoidance
- See Principle IX (Framework Research Best Practices) for research methodology

### XII. Code Quality Discipline

Code quality tools MUST be executed after implementing or modifying code. All quality violations MUST be resolved before
marking implementation tasks as complete. This principle covers frontend code quality (ESLint for TypeScript/Angular).
Backend code quality is gated by PMD via `./mvnw verify` per Principle XV (Backend Verification Discipline) — that
single pipeline already covers compilation, unit tests, and PMD static analysis, so it is the canonical backend gate.

**Rationale**: Automated code quality analysis enforces consistent code style, catches common programming errors,
detects security vulnerabilities, and prevents anti-patterns before they reach code review or production. Like tests,
code quality tools provide automated feedback that reduces manual review burden and improves codebase maintainability.

---

#### Frontend Code Quality (ESLint)

ESLint MUST be executed after implementing or modifying any Angular/TypeScript frontend code. All linting warnings and
errors MUST be resolved before marking implementation tasks as complete. Linting violations MUST be fixed without
introducing new bugs or breaking existing functionality.

**Mandatory Linting Workflow**:

1. **During Development**: Run `npm run lint` from `frontend/` directory before marking any task complete
2. **Auto-fix First**: Run `npm run lint:fix` to automatically resolve formatting and style violations
3. **Manual Resolution**: Fix remaining violations that require code changes (type safety, unused variables, etc.)
4. **Zero Tolerance**: No tasks can be marked complete with unresolved linting violations in modified files
5. **Pre-commit Advisory**: Pre-commit hooks provide warnings and auto-fixes but do NOT block commits (advisory only)
6. **CI/CD Enforcement**: GitLab CI `frontend-lint` job blocks merge requests if critical errors remain

**Linting Stages**:

- **Development (CLI)**: Execute `npm run lint` after implementing code changes to verify compliance before task
  completion
- **Pre-commit (Git Hook)**: Automatic `eslint --fix` on staged files, displays warnings, never blocks commits
- **CI/CD Pipeline**: `frontend-lint` job runs on merge requests, fails pipeline if critical errors exist

**What Qualifies as "Resolution"**:

- Auto-fixable violations (formatting, semicolons, quotes): MUST run `npm run lint:fix`
- Type safety violations (e.g., `no-explicit-any`): MUST add proper types or justified suppressions
- Unused variables/imports: MUST remove unused code or use the value if needed
- Template violations (e.g., accessibility): MUST fix HTML templates to comply with Angular/accessibility rules

**Suppression Policy**:

Linting rule suppressions (`// eslint-disable-next-line`) are permitted ONLY when:

- Legacy code requires gradual migration (document issue tracker reference)
- Third-party library types are incompatible (document library name and version)
- Framework limitation forces specific pattern (document framework version and link to issue)
- Suppression MUST include comment explaining why it's necessary and when it can be removed

**Examples of Acceptable Suppressions**:

```typescript
// eslint-disable-next-line @typescript-eslint/no-explicit-any -- Keycloak library typings incomplete in v26.2.1
function handleKeycloakCallback(token: any) { ...
}

// eslint-disable-next-line @typescript-eslint/no-unused-vars -- Required by Angular component interface
private
unused: string;
```

**Examples of Unacceptable Suppressions**:

```typescript
// Bad: No explanation
// eslint-disable-next-line @typescript-eslint/no-explicit-any
function processData(data: any) { ...
}

// Bad: Laziness, not necessity
// eslint-disable-next-line @typescript-eslint/no-unsafe-assignment -- Too hard to fix
const result = apiCall();
```

---

#### Application During Implementation

- MUST run ESLint after implementing each frontend task (component, service, template)
- MUST resolve all violations in files you modified (not entire codebase—incremental improvement)
- MUST NOT introduce new violations when fixing existing code
- MUST verify ESLint passes for your changes before marking task complete in `tasks.md`
- If quality tools reveal bugs in your code, fix the code immediately (do not suppress or skip)
- Backend code quality is enforced via PMD by `./mvnw verify` per Principle XV — same zero-tolerance rule applies

**CI/CD Behavior**:

- `frontend-lint` job runs in `test` stage
- Job executes `npm run lint` on all frontend TypeScript and HTML files
- Job FAILS if critical errors exist (severity="error")
- Job PASSES if only warnings exist (severity="warn") or no violations
- Failed linting blocks merge request until violations resolved

**Legacy Code Strategy**:

When encountering legacy files with existing quality violations during feature implementation:

1. **Immediate Action**: Fix violations in code paths you are actively modifying as part of your current task
2. **Document Remaining Violations**: When legacy violations exist in the same file but outside your modification scope,
   create a new task to address them
3. **Task Creation Requirements**:
    - Add task to current feature's `tasks.md` file (e.g., "Fix legacy linting violations in [filename]")
    - Include specific file paths and violation counts in task description
    - Mark as lower priority (can be deferred to polish phase or separate technical debt sprint)
    - Link to baseline violations documentation if available
4. **Scope Boundaries**:
    - You MUST fix violations in code you touched (functions/methods/components you modified)
    - You MUST create tasks for unrelated violations in the same file
    - You are NOT required to fix violations in entirely separate files (unless touching them)
5. **Incremental Progress**: Pre-commit hooks use `lint-staged` to lint only staged files, enabling gradual codebase
   improvement

**Cross-References**:

- See Principle X (Test Quality) for similar 100% pass rate discipline
- See Principle XV (Backend Verification Discipline) for the PMD pipeline that gates backend code quality
- See Principle I (Simplicity First) for avoiding unnecessary complexity in fixes
- See `CLAUDE.md` Linting Workflow section for detailed commands and troubleshooting

**Exceptions**: None for ESLint.

### XIII. Research Library Discipline

All research conducted during feature planning and implementation MUST be persisted to a shared research library. Before
conducting new research, the research library MUST be consulted to leverage existing findings and determine if fresh
research is needed.

**Rationale**: Research effort is expensive and findings are valuable. Without persistence, the same topics are
researched repeatedly across features, wasting time and potentially reaching inconsistent conclusions. A shared library
preserves institutional knowledge, enables staleness detection based on component versions, and ensures research builds
on prior work rather than starting from scratch.

---

#### Research Library Location and Structure

The research library is located at `.specify/memory/research-library.md` and contains categorized research entries.

**Library Structure**:

```markdown
# Research Library

## [Category: e.g., Angular, Spring Boot, Keycloak]

### [Topic: e.g., Token Refresh, Dialog Configuration]

**Date Added**: YYYY-MM-DD
**Component Version**: [e.g., Angular 20.1.0, keycloak-angular 26.2.1]
**Researched By**: [Feature spec that triggered research, e.g., specs/003-token-refresh]

**Summary**: [Brief summary of key findings]

**Key Findings**:
- Finding 1
- Finding 2

**Source URLs**:
- [URL 1]
- [URL 2]

**Applicability**: [When this research is relevant]

---
```

---

#### Mandatory Research Workflow

**Before Conducting Research**:

1. **MUST** check `.specify/memory/research-library.md` for existing entries on the topic
2. **MUST** evaluate staleness: compare entry's component version to current project version
3. **IF** existing entry is current (same major.minor version): Use existing findings, cite the entry
4. **IF** existing entry is stale (different version): Conduct new research, update the entry
5. **IF** no existing entry: Conduct new research, add new entry to library

**After Conducting Research**:

1. **MUST** add or update research library entry with findings
2. **MUST** include all required metadata (date, version, source, feature reference)
3. **MUST** categorize entry appropriately (framework, topic)
4. **SHOULD** include code examples or configuration snippets when applicable

---

#### Entry Metadata Requirements

Each research library entry MUST include:

| Field | Required | Description |
|-------|----------|-------------|
| Date Added | Yes | ISO format YYYY-MM-DD when entry was created or last updated |
| Component Version | Yes | Specific version researched (e.g., "Angular 20.1.0", "Spring Boot 3.4.0") |
| Researched By | Yes | Feature spec path that triggered the research |
| Summary | Yes | 1-2 sentence summary of key findings |
| Key Findings | Yes | Bulleted list of actionable findings |
| Source URLs | Yes | Links to official documentation, MCP tool sources |
| Applicability | No | When/where this research is relevant |

---

#### Staleness Detection Guidelines

An entry is considered **stale** when:

- **MAJOR version change**: Always re-research (e.g., Angular 19 → Angular 20)
- **MINOR version change**: Re-research if topic is API-related (e.g., 20.0.0 → 20.1.0)
- **PATCH version change**: Usually safe to use existing entry (e.g., 20.1.0 → 20.1.1)
- **Age > 6 months**: Consider re-verifying even if version unchanged (documentation may have improved)

**Version Comparison Process**:

1. Check current project version in `package.json` (frontend) or `pom.xml` (backend)
2. Compare to research entry's `Component Version` field
3. Apply staleness rules above
4. Document decision: "Used existing entry" or "Re-researched due to [reason]"

---

#### Integration with Phase 0 Research

This principle extends Principle IX (Framework Research Best Practices). During `/speckit.plan` Phase 0:

1. **First**: Consult research library for existing entries
2. **Then**: Use context7 to fill gaps or update stale entries
3. **Finally**: Persist new findings to research library

**Plan Template Integration**:

The `plan-template.md` Phase 0 section includes a research library consultation step before MCP research calls.

---

#### Research Library Maintenance

- **Cleanup**: Remove entries for deprecated/removed frameworks annually
- **Consolidation**: Merge redundant entries covering the same topic
- **Version Updates**: When upgrading major framework versions, mark relevant entries for re-research
- **Cross-Linking**: Reference related entries when topics overlap

**Cross-References**:

- See Principle IX (Framework Research Best Practices) for MCP tool usage during research
- See Principle XI (Framework-First Development) for when research is required
- See `plan-template.md` Phase 0 for research workflow integration

### XIV. DevLogger Discipline

All frontend console logging MUST use the `DevLoggerService` instead of direct `console.*` calls. The DevLoggerService
ensures all logging output is suppressed in production builds, preventing internal debugging information from leaking
to end users.

**Rationale**: Direct `console.log`, `console.warn`, `console.error`, and similar calls remain active in production
builds and expose internal implementation details, variable values, stack traces, and potentially sensitive data to
anyone who opens browser developer tools. This is both a security risk and an unprofessional user experience. Using
DevLoggerService ensures logging is development-only by leveraging Angular's `isDevMode()` check.

---

#### DevLoggerService Usage

**Location**: `frontend/src/app/services/dev-logger.service.ts`

**Injection**: Inject via constructor or `inject()` function:

```typescript
// Constructor injection
constructor(private logger: DevLoggerService) {}

// Or modern inject() function
private readonly logger = inject(DevLoggerService);
```

**Available Methods**:

| Method | Use Case |
|--------|----------|
| `logger.log(...)` | General debug output (replaces `console.log`) |
| `logger.debug(...)` | Detailed debug information (replaces `console.debug`) |
| `logger.info(...)` | Informational messages (replaces `console.info`) |
| `logger.warn(...)` | Warning messages (replaces `console.warn`) |
| `logger.error(...)` | Error messages (replaces `console.error`) |

---

#### Mandatory Practices

- MUST inject `DevLoggerService` in any component, service, or class that needs logging
- MUST use `logger.log()`, `logger.warn()`, `logger.error()`, etc. instead of direct `console.*` calls
- MUST NOT use direct `console.log()`, `console.warn()`, `console.error()`, `console.debug()`, or `console.info()` in
  frontend code
- SHOULD migrate existing direct console calls to DevLoggerService when modifying files

---

#### Examples

```typescript
// WRONG: Direct console calls leak to production
console.log('User logged in:', user);
console.error('Failed to load data:', error);
console.warn('Deprecated API usage');

// CORRECT: DevLoggerService suppresses output in production
this.logger.log('User logged in:', user);
this.logger.error('Failed to load data:', error);
this.logger.warn('Deprecated API usage');
```

---

#### Migration Strategy

When modifying existing files that contain direct `console.*` calls:

1. **Inject DevLoggerService**: Add to constructor or use `inject()`
2. **Replace console calls**: Change `console.log()` to `this.logger.log()`, etc.
3. **Verify in dev mode**: Confirm logging still works during development
4. **No production output**: Verify no console output appears in production builds

---

#### Exceptions

The following are acceptable uses of direct console calls:

- **Build/tooling scripts**: Node.js scripts, webpack configs, etc. (not shipped to browser)
- **Test files**: Test setup and debugging (`.spec.ts` files)
- **Intentional production output**: Rare cases where production console output is explicitly required (must be
  documented and approved)

---

#### ESLint Enforcement (Future)

Consider adding ESLint rule to enforce this principle:

```javascript
// eslint.config.js (future enhancement)
rules: {
  'no-console': ['warn', { allow: [] }],  // Warn on any console usage
}
```

**Cross-References**:

- See Principle XII (Code Quality Discipline) for overall code quality enforcement
- See Principle I (Simplicity First) for minimal code philosophy
- See `CLAUDE.md` Frontend Architecture section for Angular patterns

### XV. Backend Verification Discipline

After every backend code change, `./mvnw verify` MUST be run as a final step before marking any backend task as
complete. All verification errors MUST be fixed before proceeding to the next task.

**Rationale**: The Maven verify phase runs compilation, unit tests, and PMD static analysis in a single command,
providing comprehensive validation of backend changes. Running verification after every change catches issues early,
prevents accumulation of technical debt, and ensures code quality is maintained throughout development rather than
discovered during code review or CI/CD.

---

#### What `./mvnw verify` Checks

The verify phase executes the following Maven lifecycle phases in order:

1. **validate**: Validates project configuration
2. **compile**: Compiles source code
3. **test**: Runs unit tests (JUnit)
4. **package**: Creates JAR/WAR artifact
5. **verify**: Runs PMD static analysis and CPD (Copy-Paste Detection)

**PMD Analysis Includes**:

- Best Practices violations
- Error-prone code patterns
- Code style issues
- Design problems (excessive complexity, coupling)
- Security vulnerabilities

---

#### Mandatory Verification Workflow

After implementing or modifying any Java backend code:

1. **Run verification**: `./mvnw verify` from project root
2. **Review results**: Check for compilation errors, test failures, and PMD violations
3. **Fix all errors**: Address every issue before proceeding
4. **Re-run verification**: Confirm all checks pass
5. **Mark task complete**: Only after verification passes with zero errors

```bash
# From project root
./mvnw verify

# Expected output on success:
# [INFO] BUILD SUCCESS
# [INFO] ------------------------------------------------------------------------
```

---

#### Error Resolution Requirements

**Compilation Errors**:

- MUST be fixed immediately - code cannot be committed with compilation errors
- Review error messages and fix syntax, type, or import issues

**Unit Test Failures**:

- MUST be fixed immediately per Principle X (Test Quality - 100% pass rate)
- Fix production code if tests reveal bugs
- Fix test code if tests have incorrect assumptions

**PMD Violations**:

- MUST be fixed immediately - zero tolerance per existing PMD configuration
- Fix ALL violations reported by `./mvnw verify`, including pre-existing ones — never dismiss a violation as "pre-existing" or "not introduced by this change"
- Use PMD HTML reports at `target/reports/pmd.html` for detailed issue descriptions
- See `specs/042-pmd-static-analysis/quickstart.md` for rule-specific guidance

**CPD (Copy-Paste Detection)**:

- MUST be fixed immediately - duplicated code blocks must be refactored
- Review `target/reports/cpd.html` for identified duplications
- Extract common code to shared utilities or services

---

#### When to Run Verification

| Scenario | Action |
|----------|--------|
| After implementing a new Java class | Run `./mvnw verify` |
| After modifying existing Java code | Run `./mvnw verify` |
| After fixing a bug | Run `./mvnw verify` |
| After refactoring | Run `./mvnw verify` |
| Before marking task complete | Run `./mvnw verify` |
| Before creating a commit | Run `./mvnw verify` |

---

#### Quick Verification Commands

```bash
# Full verification (recommended)
./mvnw verify

# Quick PMD-only check (when tests were recently run)
./mvnw pmd:check pmd:cpd-check

# Skip tests for quick compile + PMD (use sparingly)
./mvnw verify -DskipTests
# WARNING: Still run full verify before marking task complete
```

---

#### Integration with Task Workflow

When implementing backend tasks from `tasks.md`:

1. **Start task**: Mark task as `in_progress`
2. **Implement changes**: Write/modify Java code
3. **Run verification**: Execute `./mvnw verify`
4. **Fix issues**: Address any errors (repeat verification until passing)
5. **Mark complete**: Only mark task as `completed` after verification passes

**Example Task Workflow**:

```markdown
- [ ] T015 [US1] Implement RefereeService in src/main/java/.../RefereeService.java
```

Implementation steps:

1. Write `RefereeService.java`
2. Run `./mvnw verify`
3. Fix any PMD violations (e.g., add null checks, reduce complexity)
4. Run `./mvnw verify` again - confirm BUILD SUCCESS
5. Check off task: `[x] T015 [US1] Implement RefereeService...`

---

#### Exceptions

None. All backend code changes require verification before task completion. No exceptions for:

- "Small" changes - even one-line changes can introduce issues
- "Obvious" fixes - verification confirms correctness
- Time pressure - technical debt costs more to fix later
- "Pre-existing" violations - if `./mvnw verify` reports a PMD violation, fix it regardless of whether it was introduced by the current change

**Cross-References**:

- See Principle X (Test Quality) for 100% test pass rate requirement
- See Principle XII (Code Quality Discipline) for ESLint (frontend) context — backend code quality lives in this principle (PMD)
- See `CLAUDE.md` PMD Static Analysis section for detailed PMD configuration
- See `specs/042-pmd-static-analysis/quickstart.md` for PMD setup and usage

### XVI. Backend Logic Discipline

Heavy business logic, calculations, and data processing MUST be implemented in the backend. The frontend is a thin
presentation layer responsible for displaying data and capturing user input—NOT for processing business rules.

**Rationale**: Centralizing logic in the backend ensures maintainability, testability, security, and consistency.
Backend code can be properly unit tested, logged, validated, and secured. Frontend code runs in an untrusted
environment (user's browser) and is harder to test comprehensively. Duplicating logic across frontend and backend
creates synchronization problems and increases maintenance burden.

---

#### What Belongs in the Backend

**MUST be in Backend (Java/Spring Boot)**:

- Business rule validation (e.g., "referee cannot officiate their own team's games")
- Data calculations (e.g., sorting, filtering, aggregations, statistics)
- Constraint logic (e.g., TimeFold solver constraints)
- Data transformations (e.g., DTO mapping, format conversions)
- Security decisions (e.g., authorization checks, tenant isolation)
- Persistence logic (e.g., entity relationships, cascade rules)
- External service integrations (e.g., API calls, file processing)
- Complex filtering and sorting algorithms
- Any logic that affects data integrity

---

#### What Belongs in the Frontend

**Frontend (Angular/TypeScript) Responsibilities**:

- Rendering UI components and layouts
- Displaying data received from backend
- Capturing user input (forms, clicks, gestures)
- Client-side form validation (for UX—backend MUST re-validate)
- UI state management (dialogs open/closed, selected items, view modes)
- Navigation and routing
- Calling backend APIs and handling responses
- Error message display (messages from backend)
- Simple display transformations (e.g., date formatting for display)

---

#### Anti-Patterns to Avoid

**WRONG: Business logic in frontend**:

```typescript
// WRONG: Sorting logic in Angular component
const sortedReferees = referees.sort((a, b) => {
  // Complex sorting with multiple criteria, availability checks, etc.
  if (a.isAvailable && !b.isAvailable) return -1;
  if (a.gamesThisSeason < b.gamesThisSeason) return -1;
  // ... more business rules
});
```

**CORRECT: Backend handles sorting**:

```typescript
// CORRECT: Frontend just displays what backend returns
this.refereeService.getSortedReferees(criteria).subscribe(referees => {
  this.referees = referees; // Already sorted by backend
});
```

**WRONG: Calculations in frontend**:

```typescript
// WRONG: Statistics calculation in component
const stats = {
  totalGames: games.length,
  assignedGames: games.filter(g => g.refereeId).length,
  availableReferees: referees.filter(r => this.checkAvailability(r, date)).length,
  // ... complex availability logic
};
```

**CORRECT: Backend provides calculated data**:

```typescript
// CORRECT: Backend calculates and returns statistics
this.statsService.getDashboardStats().subscribe(stats => {
  this.stats = stats; // Pre-calculated by backend
});
```

---

#### When Frontend Logic is Acceptable

Simple, UI-only logic is acceptable in the frontend:

- **Pagination controls**: Page number, items per page (but backend does the actual pagination)
- **View toggles**: List vs card view, dark mode, expanded/collapsed sections
- **Local filtering for display**: Hiding already-loaded items (backend did the real filtering)
- **Form field visibility**: Show/hide fields based on other field values
- **Input formatting**: Phone number formatting as user types (display only)
- **Loading states**: Showing spinners, skeleton screens

---

#### Enforcement

When implementing features:

1. **During planning**: Identify all business logic and ensure it's assigned to backend tasks
2. **During implementation**: If you find yourself writing loops, calculations, or business rules in Angular—STOP and
   move it to the backend
3. **Code review**: Reject PRs with business logic in frontend code
4. **Testing**: Business logic tests belong in JUnit (backend), not Jasmine (frontend)

---

#### Integration with Other Principles

- **Principle I (KISS)**: Backend logic is simpler to test and maintain in one place
- **Principle III (JPA Best Practices)**: All data manipulation flows through properly managed entities
- **Principle XI (Framework-First)**: Use Spring services for logic, Angular services for API calls only
- **Principle XV (Backend Verification)**: `./mvnw verify` catches logic errors in backend

**Cross-References**:

- See Principle I (Simplicity First) for avoiding complexity
- See Principle III (JPA Best Practices) for data layer patterns
- See Principle XI (Framework-First Development) for using framework features

### XVII. Explore Tool Discipline

During `/speckit.specify` and `/speckit.plan` phases, the Explore tool (Task tool with `subagent_type=Explore`) MUST
ALWAYS be used to explore the codebase before making design decisions. Codebase exploration is mandatory—not optional—
for understanding existing patterns, discovering related implementations, and informing specification and planning
artifacts.

**Rationale**: Effective specifications and implementation plans require deep understanding of the existing codebase.
Skipping exploration leads to designs that conflict with existing patterns, duplicate existing functionality, or miss
integration points. The Explore tool provides efficient, thorough codebase analysis that would be tedious and error-prone
with manual file-by-file inspection.

---

#### When to Use the Explore Tool

**MUST use Explore tool during `/speckit.specify`**:

- Discovering existing implementations related to the feature
- Understanding how similar features are currently implemented
- Finding UI components, services, or patterns to reuse
- Identifying integration points and dependencies
- Understanding data flow and entity relationships

**MUST use Explore tool during `/speckit.plan`**:

- Locating files that will need modification
- Understanding existing architecture and patterns
- Finding test patterns and conventions
- Discovering configuration and setup requirements
- Identifying potential conflicts or constraints

---

#### How to Use the Explore Tool

Use the Task tool with `subagent_type=Explore` and provide a clear exploration query:

```
Task tool with:
- subagent_type: "Explore"
- prompt: "[Your exploration question]"
- description: "Explore [topic]"
```

**Effective Exploration Queries**:

- "How is referee unavailability currently implemented in the codebase?"
- "Find all Angular components that display game information"
- "What patterns are used for form validation in this project?"
- "How does the backend handle entity updates with relationships?"
- "Find existing implementations of drag-and-drop functionality"
- "What services interact with the Team entity?"
- "How are dialogs structured and styled in this project?"

---

#### Thoroughness Levels

Specify the desired thoroughness when calling the Explore tool:

| Level | Use When | Description |
|-------|----------|-------------|
| `quick` | Simple lookups, known patterns | Basic search, few locations |
| `medium` | Most exploration tasks | Moderate exploration, multiple locations |
| `very thorough` | Complex features, unknown territory | Comprehensive analysis, all naming conventions |

**Example with thoroughness**:

```
Task tool with:
- subagent_type: "Explore"
- prompt: "very thorough: How is multi-tenancy implemented across all layers (entity, service, controller)?"
- description: "Explore multi-tenancy"
```

---

#### Integration with Other Principles

- **Principle IX (Framework Research)**: Explore tool for codebase; context7 for framework docs
- **Principle XI (Framework-First)**: Explore helps discover existing framework integrations to reuse
- **Principle XIII (Research Library)**: Document exploration findings that may benefit future features

---

#### Anti-Patterns to Avoid

**WRONG: Skipping exploration**:

```markdown
## Technical Approach
We will create a new RefereeAvailabilityService...
```
*Problem: Did not check if similar service already exists*

**WRONG: Manual file-by-file inspection**:

```
Read frontend/src/app/services/referee.service.ts
Read frontend/src/app/services/game.service.ts
Read frontend/src/app/services/team.service.ts
... (tedious and incomplete)
```
*Problem: Slow, incomplete, misses patterns*

**CORRECT: Using Explore tool**:

```
Task tool with subagent_type=Explore:
"How are referee-related services structured? What patterns do they follow?"
```
*Result: Comprehensive overview of patterns, relationships, and conventions*

---

#### Mandatory Exploration Checkpoints

**During `/speckit.specify`**:

- [ ] Explored existing related implementations
- [ ] Identified components/services to reuse
- [ ] Understood current data model and relationships

**During `/speckit.plan`**:

- [ ] Explored files requiring modification
- [ ] Identified integration points
- [ ] Discovered test patterns and conventions

**Cross-References**:

- See Principle IX (Framework Research Best Practices) for external documentation research
- See Principle XI (Framework-First Development) for leveraging existing functionality
- See Principle XIII (Research Library Discipline) for persisting valuable findings

## Technical Constraints

### Technology Stack Compliance

- **Frontend**: Angular 20+, TypeScript 5.x, Angular CDK primitives, `@lucide/angular`, RxJS, ESLint 9.x with
  typescript-eslint and angular-eslint
- **Backend**: Spring Boot 4.x, Java 25, Hibernate 7.x, PostgreSQL 15
- **Optimization**: TimeFold Solver (constraint satisfaction for referee assignments)
- **Authentication**: Keycloak with OAuth2/JWT (organization-based multi-tenancy)
- **Testing**: Jasmine/Karma (frontend unit), JUnit/Mockito (backend unit), Playwright (E2E)
- **Monitoring**: Glowroot APM (embedded, accessible at port 4000)
- **Code Quality**: ESLint for frontend (Angular recommended presets, lint-staged), PMD for backend (runs as part of
  `./mvnw verify` per Principle XV)

**Rationale**: Standardizing on proven technologies reduces context switching, ensures team expertise, and simplifies
dependency management. ESLint and PMD enforce consistent code quality across frontend and backend.

### Database & Persistence

- All schema changes MUST use Flyway migrations (never modify existing migrations)
- Multi-tenancy uses DISCRIMINATOR strategy with `@TenantId` on all entities
- Native SQL queries MUST manually add tenant filtering conditions
- Follow JPA best practices documented in `CLAUDE.md`

**Rationale**: Flyway ensures repeatable deployments, version-controlled schema evolution, and rollback capability.
Manual tenant filtering in native SQL prevents tenant isolation bypass.

### Frontend Architecture

- Application is Client-Side Rendered (CSR) SPA served by nginx
- SSR files exist but are NOT used (do not enable without explicit requirement)
- State management uses RxJS patterns (Services with BehaviorSubject/Observable)
- Routing follows Angular best practices with lazy loading
- Use browser `localStorage` for user preferences that persist across sessions
- All user-facing content MUST be in Dutch (see Principle VIII)
- All Angular artifacts MUST be scaffolded using Angular CLI (see Principle XI)
- ESLint configuration uses Angular recommended presets with progressive severity strategy (see Principle XII)

**Rationale**: CSR simplifies deployment, reduces infrastructure complexity, and matches current application needs. SSR
would add operational overhead without clear benefit. ESLint integration ensures code quality and consistency.

## Development Workflow

### Feature Specification Process

1. User provides natural language feature description
2. Run `/speckit.specify` to create feature spec with user stories and requirements
3. Clarify ambiguities via `/speckit.clarify` (ask targeted questions, encode answers in spec)
4. Run `/speckit.plan` to generate implementation plan with technical design
5. Run `/speckit.tasks` to create dependency-ordered task list organized by user story
6. Run `/speckit.implement` to execute task list (or implement manually with spec guidance)

**Required Artifacts per Feature** (in `/specs/###-feature-name/`):

- `spec.md` - User scenarios, requirements, success criteria
- `plan.md` - Technical approach, architecture decisions, complexity justification
- `tasks.md` - Executable task list organized by user story with dependencies
- `data-model.md` - Entity definitions, relationships, persistence strategy (if applicable)
- `quickstart.md` - Setup and testing instructions for the feature (if complex)
- `contracts/` - API contracts, service interfaces, shared schemas (if applicable)
- `checklists/` - Custom validation checklists (optional)

#### Success Criteria Guidelines

Success Criteria in `spec.md` MUST focus on **functional outcomes that can be verified through code implementation and
unit testing**. They describe WHAT the feature accomplishes from a user/business perspective, not HOW it performs under
load or operational conditions.

**What Success Criteria SHOULD Include**:

- Functional completeness: "Users can assign both game category and age category to a team"
- Data integrity: "Category assignments persist correctly across 100% of create, update, and view operations"
- User capability: "Users can distinguish between different age categories by color alone in 90% of cases"
- Feature correctness: "100% of teams with game category B display age category visual indicators"
- User workflow completion: "Users can complete category assignment on first attempt in 95% of cases"
- Business rule compliance: "All B-category teams require age category assignment before save"

**What Success Criteria SHOULD NOT Include**:

- **Performance metrics**: "Team viewing interfaces load and render category indicators in under 2 seconds for lists
  containing up to 100 teams"
    - WHY NOT: Performance is an operational concern validated through load testing and monitoring, not unit tests
    - WHERE INSTEAD: Document in separate "Performance Requirements" section or in `plan.md`

- **Error rate metrics**: "User errors related to category assignment occur in less than 5% of team save operations"
    - WHY NOT: Error rates are operational metrics measured in production, not during code development
    - WHERE INSTEAD: Document in "Quality Goals" or "Monitoring" section, or track via Glowroot APM

- **Scale/concurrency metrics**: "System handles 1000 concurrent users without degradation"
    - WHY NOT: Scale and concurrency are infrastructure/performance concerns, not functional outcomes
    - WHERE INSTEAD: Document in "Non-Functional Requirements" or "Performance Requirements" section

**Rationale**: Success Criteria guide code implementation and unit test design. Performance metrics, error rates, and
operational SLAs are important but belong in separate sections since they require different validation methods (load
testing, monitoring, production metrics) than code verification and unit testing.

**Examples of Well-Formed Success Criteria**:

```markdown
## Success Criteria

- **SC-001**: Users can assign both game category and age category to teams imported from games
- **SC-002**: 100% of teams with game category B display age category visual indicators with correct colors
- **SC-003**: Age category field is disabled/hidden for 100% of teams with game category A
- **SC-004**: Users can update category assignments and changes persist across all viewing interfaces
- **SC-005**: Validation prevents saving B-category teams without age category assignment in 100% of cases
```

**Examples of Metrics Belonging Elsewhere**:

```markdown
## Performance Requirements (separate section)

- **PR-001**: Team list view renders within 2 seconds for up to 100 teams (measured via Playwright E2E timing)
- **PR-002**: Category update operations complete within 500ms at p95 (monitored via Glowroot)

## Quality Goals (separate section)

- **QG-001**: User error rate for category assignment < 5% (tracked via analytics)
- **QG-002**: System supports 10 concurrent category editors without data corruption (validated via load testing)
```

### Code Review Requirements

- All pull requests MUST reference the feature specification
- Complexity violations (from constitution principles) MUST be justified in `plan.md`
- Tests MUST pass at 100% rate if test coverage is required for the feature (Principle X)
- ESLint MUST pass with zero violations in modified frontend files (Principle XII)
- PMD MUST pass with zero violations on modified backend files (Principle XV — `./mvnw verify`)
- No merge without verification of multi-tenancy isolation (if touching domain entities)
- Success Criteria from spec.md MUST be functionally validated (no performance metrics required in Success Criteria)
- Performance requirements (if documented separately) SHOULD be validated before production deployment
- Frontend user-facing content MUST be in Dutch (Principle VIII compliance)
- Framework-first development verified: custom code has documented justification (Principle XI compliance)
- Angular CLI usage verified: all new Angular artifacts created via CLI commands (Principle XI compliance)

### Branching & Commits

- Feature branches named `###-feature-name` (e.g., `002-referee-list-views`)
- Commit messages follow conventional format: `type(scope): description`
- Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`
- Commits should be atomic (one logical change per commit)

### Quality Gates

- **Before Implementation**: Constitution Check in `plan.md` MUST pass, framework research completed (Principle XI),
  SPOF identified for E2E test if applicable (Principle V)
- **During Implementation**: Task completion tracked, Angular CLI used for artifact creation, tests written before code
  (if required), 100% test pass rate enforced (Principle X), ESLint pass enforced after each frontend task
  (Principle XII), `./mvnw verify` pass enforced after each backend task — which runs PMD (Principle XV)
- **Before Merge**: All acceptance scenarios from spec.md MUST be validated, 100% unit test pass rate verified, single
  E2E test (SPOF) passes if defined in spec.md, 100% ESLint pass rate verified for modified frontend files,
  `./mvnw verify` passes with zero errors (which covers PMD), framework-first compliance verified, Angular CLI usage
  verified, functional Success Criteria validated
- **Post-Merge**: Monitor Glowroot for performance regressions (if performance requirements documented), validate
  operational metrics

## Governance

### Amendment Process

This constitution can be amended when practices evolve or new principles emerge. Amendments require:

1. Documented rationale for the change (why current constitution is insufficient)
2. Impact assessment on existing features and in-flight work
3. Update to constitution version (see versioning rules below)
4. Propagation of changes across dependent templates (plan, spec, tasks templates)
5. Sync Impact Report (HTML comment) prepended to constitution file

### Versioning Policy

Constitution follows semantic versioning (`MAJOR.MINOR.PATCH`):

- **MAJOR**: Backward incompatible governance changes (principle removal/redefinition requiring code rework)
- **MINOR**: New principle/section added or materially expanded guidance (additive, no breaking changes)
- **PATCH**: Clarifications, wording improvements, typo fixes (no semantic changes)

### Compliance Review

- All PRs and code reviews MUST verify compliance with constitution principles
- Complexity MUST be justified when violating "Simplicity First" principle
- Agent-specific instructions (e.g., "CLAUDE") in templates are acceptable but should not override core principles
- Use `CLAUDE.md` for runtime development guidance (detailed technical instructions, common issues, architecture
  deep-dives)

### Runtime Guidance

For detailed technical guidance during development (beyond constitutional principles), refer to:

- `CLAUDE.md` - Comprehensive development commands, architecture details, common pitfalls, linting workflow
- `docs/` - Domain-specific documentation (auth, multi-tenancy, solver, monitoring)
- Feature specs in `specs/###-feature-name/` - Feature-specific requirements and design decisions

**Version**: 3.2.0 | **Ratified**: 2025-11-16 | **Last Amended**: 2025-12-24
