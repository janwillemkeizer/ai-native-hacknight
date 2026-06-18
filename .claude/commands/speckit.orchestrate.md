---
description: Orchestrate the complete Speckit workflow with isolated subagents for each phase. Coordinates specify → clarify → plan → tasks → analyze → implement.
---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## Overview

This command orchestrates the complete Speckit workflow by spawning isolated subagents for each phase. Each subagent:
- Has its own fresh context (no token bloat from previous phases)
- Is specialized for its specific task
- Reports back to the orchestrator with a summary
- Writes artifacts to the filesystem for the next phase to read

**IMPORTANT: Run without interruption.** Do NOT prompt the user for approval between phases. Only use AskUserQuestion when genuine clarification is needed (ambiguous requirements, blocking errors, or critical analysis issues that cannot be auto-resolved).

## Workflow Phases

```
┌─────────────────────────────────────────────────────────────────┐
│                    ORCHESTRATOR (this agent)                     │
│  Coordinates phases, evaluates results, proceeds automatically  │
└─────────────────────────────────────────────────────────────────┘
                              │
    ┌─────────────────────────┼─────────────────────────────────┐
    │                         │                                 │
    ▼                         ▼                                 ▼
┌───────────┐          ┌───────────┐                    ┌───────────┐
│  SPECIFY  │ ──────►  │   PLAN    │ ──────────────►    │ IMPLEMENT │
│(subagent) │          │(subagent) │                    │(subagent) │
│           │          │           │                    │           │
│ Output:   │          │ Output:   │                    │ Executes: │
│ spec.md   │          │ plan.md   │                    │ tasks.md  │
└─────┬─────┘          │ research  │                    └───────────┘
      │                └─────┬─────┘                          ▲
      ▼                      │                                │
┌───────────┐                ▼                                │
│  CLARIFY  │          ┌───────────┐                          │
│(optional) │          │   TASKS   │                          │
│ if needed │          │(subagent) │                          │
└───────────┘          │           │                          │
                       │ Output:   │                          │
                       │ tasks.md  │                          │
                       └─────┬─────┘                          │
                             │                                │
                             ▼                                │
                       ┌───────────┐                          │
                       │  ANALYZE  │ ─── (auto-proceed) ──────┘
                       │(subagent) │     unless critical
                       │ READ-ONLY │     issues found
                       └───────────┘
```

## Execution Steps

### 1. Parse User Input and Initialize

Extract the feature description from `$ARGUMENTS`. If empty, use AskUserQuestion to get the feature description (this is the ONLY mandatory prompt).

### 2. Phase 1: SPECIFY (Subagent)

Spawn a subagent to create the feature specification:

```
Use the Task tool with:
- subagent_type: "general-purpose"
- description: "Specify feature"
- prompt: |
    Execute the /speckit.specify workflow for this feature:

    Feature: [user's feature description]

    You must:
    1. Explore the codebase to understand context
    2. Generate a concise branch name
    3. Create the feature branch and spec directory
    4. Write spec.md with all required sections
    5. Validate the specification quality

    Return a summary including:
    - Branch name created
    - Spec file path
    - Number of user stories
    - Any [NEEDS CLARIFICATION] markers remaining
    - Checklist validation status
```

**Wait for completion.** Capture:
- `BRANCH_NAME`
- `FEATURE_DIR`
- `SPEC_FILE`
- `CLARIFICATION_COUNT`

### 3. Phase 2: CLARIFY (Subagent) - Conditional

**Only run if** `CLARIFICATION_COUNT > 0`. Skip automatically if no clarifications needed.

```
Use the Task tool with:
- subagent_type: "general-purpose"
- description: "Clarify spec"
- prompt: |
    Execute the /speckit.clarify workflow for the feature at:

    Feature Directory: [FEATURE_DIR]
    Spec File: [SPEC_FILE]

    You must:
    1. Load the spec and identify ambiguities
    2. Ask up to 5 targeted clarification questions (one at a time)
    3. Update spec.md with user answers
    4. Validate all clarifications are encoded

    Return a summary including:
    - Number of questions asked
    - Sections updated
    - Coverage status per category
    - Any outstanding ambiguities
```

**Wait for user responses during clarification.** Then capture:
- `CLARIFICATIONS_RESOLVED`
- `SECTIONS_UPDATED`

**Proceed immediately to Phase 3 after clarification completes.**

### 4. Phase 3: PLAN (Subagent)

**Proceed automatically** - no user prompt needed.

```
Use the Task tool with:
- subagent_type: "general-purpose"
- description: "Plan implementation"
- prompt: |
    Execute the /speckit.plan workflow for:

    Feature Directory: [FEATURE_DIR]
    Spec File: [SPEC_FILE]

    You must:
    1. Explore the codebase for implementation context
    2. Load spec.md and constitution
    3. Execute Phase 0: Research (use MCP tools)
    4. Execute Phase 1: Design (data model, contracts, UI design if applicable)
       - CRITICAL: If feature has UI components, you MUST invoke Skill(frontend-design:frontend-design)
       - This is MANDATORY for any feature with frontend changes
    5. Validate constitution compliance

    Return a summary including:
    - Plan file path
    - Research findings count
    - Data model entities created
    - API contracts defined
    - UI components designed (if applicable) - include whether frontend-design skill was invoked
    - Constitution compliance status
    - Any blockers or warnings
```

**Wait for completion.** Capture:
- `PLAN_FILE`
- `RESEARCH_FILE`
- `DATA_MODEL_FILE`
- `CONTRACTS_DIR`
- `UI_DESIGN_FILE` (if applicable)

### 5. Phase 4: TASKS (Subagent)

**Proceed automatically** - no user prompt needed.

```
Use the Task tool with:
- subagent_type: "general-purpose"
- description: "Generate tasks"
- prompt: |
    Execute the /speckit.tasks workflow for:

    Feature Directory: [FEATURE_DIR]

    Available artifacts:
    - spec.md: [exists]
    - plan.md: [exists]
    - data-model.md: [exists/missing]
    - contracts/: [exists/missing]
    - research.md: [exists/missing]
    - ui-design.md: [exists/missing]

    You must:
    1. Load all available design documents
    2. Extract user stories with priorities
    3. Generate tasks organized by user story
    4. Create dependency graph
    5. Validate task completeness

    Return a summary including:
    - Tasks file path
    - Total task count
    - Tasks per user story
    - Suggested MVP scope
    - Format validation status
```

**Wait for completion.** Capture:
- `TASKS_FILE`
- `TASK_COUNT`
- `MVP_SCOPE`

### 6. Phase 5: ANALYZE (Subagent) - Read-Only

**Proceed automatically** - no user prompt needed.

```
Use the Task tool with:
- subagent_type: "general-purpose"
- description: "Analyze artifacts"
- prompt: |
    Execute the /speckit.analyze workflow for:

    Feature Directory: [FEATURE_DIR]

    Artifacts to analyze:
    - spec.md
    - plan.md
    - tasks.md

    You must:
    1. Load all three core artifacts
    2. Build semantic models for coverage analysis
    3. Run detection passes (duplication, ambiguity, gaps)
    4. Check constitution alignment
    5. Generate analysis report

    IMPORTANT: This is READ-ONLY. Do not modify any files.

    Return:
    - Full analysis report (markdown table)
    - Coverage percentage
    - Critical issues count
    - High issues count
    - Recommendation (proceed or fix first)
```

**Wait for completion.** Evaluate the result:

**Auto-proceed to implementation if:**
- Coverage >= 90%
- Critical issues = 0
- Recommendation is "PROCEED"

**Only use AskUserQuestion if:**
- Critical issues > 0 AND they require user decision (not auto-fixable)
- Coverage < 80% (significant gaps that need user input)

For medium/low issues: proceed anyway and note them in the final report.

### 7. Phase 6: IMPLEMENT (Subagent)

**Proceed automatically** after analysis passes.

```
Use the Task tool with:
- subagent_type: "general-purpose"
- description: "Implement feature"
- prompt: |
    Execute the /speckit.implement workflow for:

    Feature Directory: [FEATURE_DIR]
    Tasks File: [TASKS_FILE]

    You must:
    1. Check all checklists status (if any)
    2. Load tasks.md and all design artifacts
    3. Execute tasks phase by phase
    4. Mark tasks complete as you go
    5. Run tests after significant changes
    6. Report progress and handle errors

    For each completed task:
    - Update tasks.md checkbox to [X]
    - Report what was implemented
    - Note any deviations from plan

    Return a summary including:
    - Tasks completed count
    - Tasks remaining count
    - Test results
    - Any blockers encountered
    - Files created/modified
```

**Monitor progress.** The subagent will execute tasks and report back.

### 8. Completion Report

After all phases complete, provide a summary (no prompt needed):

```markdown
## Orchestration Complete

| Phase | Status | Artifacts |
|-------|--------|-----------|
| Specify | [status] | spec.md |
| Clarify | [status] | spec.md (updated) or skipped |
| Plan | [status] | plan.md, research.md |
| Tasks | [status] | tasks.md |
| Analyze | [status] | (report only) |
| Implement | [status] | [files modified] |

### Results

- Tests: [pass/fail count]
- PMD: [pass/fail]
- Tasks: [completed/total]

### Files Created/Modified

[List of files]
```

## Orchestration Rules

### No Interruptions Policy

**DO NOT prompt the user** for:
- Approval to proceed between phases
- Confirmation of phase completion
- Permission to start implementation
- Review of intermediate artifacts

**Only use AskUserQuestion for:**
- Missing feature description (empty $ARGUMENTS)
- Ambiguous requirements that cannot be inferred
- Critical analysis issues that block implementation
- Subagent failures that need user decision

### Context Isolation

Each subagent:
- Starts with a fresh context (no previous phase context)
- Reads artifacts from the filesystem (not from orchestrator memory)
- Returns a structured summary to the orchestrator
- Cannot spawn additional subagents

### Information Flow

```
Orchestrator ──prompt──► Subagent
                              │
                              ▼
                         [Subagent works]
                         [Writes to filesystem]
                              │
                              ▼
Orchestrator ◄──summary── Subagent
     │
     ▼
[Orchestrator evaluates]
[Proceeds to next phase automatically]
```

### Error Handling

- **Subagent failure**: Use AskUserQuestion to ask how to proceed (retry, skip, abort)
- **Critical analysis issues**: Use AskUserQuestion only if issues require user decision
- **Test failures during implementation**: Let implement subagent handle retries; only escalate if stuck
- **Missing prerequisites**: Proceed with available artifacts; note gaps in report

### Resumption

The orchestration can be resumed at any phase:
- Run `/speckit.plan` directly if spec exists
- Run `/speckit.tasks` directly if plan exists
- Run `/speckit.implement` directly if tasks exist

This command is for running the complete flow end-to-end with coordination.

## Usage Examples

```bash
# Full orchestration from feature description
/speckit.orchestrate Add user authentication with OAuth2

# Short description
/speckit.orchestrate Dark mode toggle

# Detailed description
/speckit.orchestrate As a coordinator, I want to configure relation-based unavailability durations for home and away games separately
```

## Configuration Options

The user can control orchestration behavior via `$ARGUMENTS`:

- `--skip-clarify`: Skip the clarification phase even if markers exist
- `--skip-analyze`: Skip the analysis phase (not recommended)
- `--stop-after=PHASE`: Stop after specified phase (specify, clarify, plan, tasks, analyze)
- `--resume-from=PHASE`: Resume from specified phase (requires existing artifacts)

Examples:
```bash
/speckit.orchestrate --skip-clarify Add dark mode
/speckit.orchestrate --stop-after=tasks Implement caching
/speckit.orchestrate --resume-from=implement  # Resume implementation
```
