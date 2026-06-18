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
