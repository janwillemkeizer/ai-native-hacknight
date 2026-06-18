# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]

**Input**: Feature specification from `/docs/features/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `__SPECKIT_COMMAND_PLAN__` command. See `.specify/templates/plan-template.md` for the execution workflow.

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

## Technical Context

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for the project. The structure here is presented in advisory capacity to guide
  the iteration process.
-->

**Language/Version**: [e.g., Python 3.11, Swift 5.9, Rust 1.75 or NEEDS CLARIFICATION]

**Primary Dependencies**: [e.g., FastAPI, UIKit, LLVM or NEEDS CLARIFICATION]

**Storage**: [if applicable, e.g., PostgreSQL, CoreData, files or N/A]

**Testing**: [e.g., pytest, XCTest, cargo test or NEEDS CLARIFICATION]

**Target Platform**: [e.g., Linux server, iOS 15+, WASM or NEEDS CLARIFICATION]

**Project Type**: [e.g., library/cli/web-service/mobile-app/compiler/desktop-app or NEEDS CLARIFICATION]

**Performance Goals**: [domain-specific, e.g., 1000 req/s, 10k lines/sec, 60 fps or NEEDS CLARIFICATION]

**Constraints**: [domain-specific, e.g., <200ms p95, <100MB memory, offline-capable or NEEDS CLARIFICATION]

**Scale/Scope**: [domain-specific, e.g., 10k users, 1M LOC, 50 screens or NEEDS CLARIFICATION]

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

[Gates determined based on constitution file]

## Project Structure

### Documentation (this feature)

```text
docs/features/[###-feature]/
├── plan.md              # This file (__SPECKIT_COMMAND_PLAN__ command output)
├── research.md          # Phase 0 output (__SPECKIT_COMMAND_PLAN__ command)
├── data-model.md        # Phase 1 output (__SPECKIT_COMMAND_PLAN__ command)
├── quickstart.md        # Phase 1 output (__SPECKIT_COMMAND_PLAN__ command)
├── contracts/           # Phase 1 output (__SPECKIT_COMMAND_PLAN__ command)
└── tasks.md             # Phase 2 output (__SPECKIT_COMMAND_TASKS__ command - NOT created by __SPECKIT_COMMAND_PLAN__)
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
# [REMOVE IF UNUSED] Option 1: Single project (DEFAULT)
src/
├── models/
├── services/
├── cli/
└── lib/

tests/
├── contract/
├── integration/
└── unit/

# [REMOVE IF UNUSED] Option 2: Web application (when "frontend" + "backend" detected)
backend/
├── src/
│   ├── models/
│   ├── services/
│   └── api/
└── tests/

frontend/
├── src/
│   ├── components/
│   ├── pages/
│   └── services/
└── tests/

# [REMOVE IF UNUSED] Option 3: Mobile + API (when "iOS/Android" detected)
api/
└── [same as backend above]

ios/ or android/
└── [platform-specific structure: feature modules, UI flows, platform tests]
```

**Structure Decision**: [Document the selected structure and reference the real
directories captured above]

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
---

<!-- BEGIN app-workflow:plan-gates -->
## App Workflow Planning Gates

### Codebase Exploration

- [ ] Existing related implementation inspected
- [ ] Reusable services/components/patterns identified
- [ ] Data model and integration points understood
- [ ] Files likely to change listed

### Research Library And Current Documentation

- [ ] `.specify/memory/research-library.md` checked before new research
- [ ] Current framework/API documentation consulted where behavior may have changed
- [ ] New or updated research findings persisted when they will be reused

### Call-Site Impact Analysis

Complete this section for any change to existing behavior. Skip only for purely additive work.

| Affected Method/Surface | Call Site | Current Guarantee | Required Change | Task Coverage |
|-------------------------|-----------|-------------------|-----------------|---------------|
| [name] | [file/method] | [behavior] | [change] | [task id] |

### Touched-File Health Audit

Complete for every EXISTING file this plan modifies. All counts come from `wc -l` / `grep -c`
run during planning — never from memory.

| File | Lines now | Pattern this change adds | Existing instances | Disposition |
|------|-----------|--------------------------|--------------------|-------------|
| [path] | [wc -l] | [e.g. optimistic-update save method] | [grep count] | [new-pattern / 2nd-instance / extract-first → task id] |

- Adding a **3rd or later instance** of a pattern to a file REQUIRES the `extract-first`
  disposition: a task in this feature extracts the shared helper (pinning current behavior
  with tests), migrates the existing copies, and implements the new case via the helper.
  "Mirror the existing pattern exactly" is NOT a valid plan for a 3rd copy.
- "No existing methods change" is not a virtue when the addition duplicates them — additive
  non-invasiveness is how ten copies of one save flow accreted (2026-06-12 refactors).
- A file at or within 10% of its ESLint `max-lines` budget gets an extraction task BEFORE
  feature code lands in it (budgets: 600 lines; frozen shrink-only caps in eslint.config.js).

### UI Design-System Check

- [ ] Coordinator frontend uses Angular CDK primitives, `@lucide/angular`, and SCSS design tokens
- [ ] No separate component library is introduced unless explicitly approved for this feature scope
- [ ] User-facing text remains Dutch (`nl-NL`)
<!-- END app-workflow:plan-gates -->
