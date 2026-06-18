---
name: update-speckit
description: Use when user asks to update, upgrade, or reinstall Spec Kit (specify CLI or .specify/ project files). Covers safe upgrade with protection of customized constitution and research library.
---

# Update Spec Kit

Safely upgrade the Spec Kit CLI and project files using 3-way merge to preserve user customizations while accepting upstream improvements.

## Affected Paths

The upgrade touches three locations — ALL must be checked, backed up, and merged:

- `.specify/` (templates, scripts, memory)
- `.claude/commands/speckit.*` (slash commands)
- `.claude/skills/speckit-*` (subagent skills)

## Pre-flight Checks

```bash
# 1. Verify specify CLI is available
which specify

# 2. Verify .specify/ directory exists
ls .specify/

# 3. Verify git working tree is clean for ALL affected paths
git diff --quiet HEAD -- .specify/ .claude/skills/speckit-* .claude/commands/speckit.*
git diff --quiet -- .specify/ .claude/skills/speckit-* .claude/commands/speckit.*
```

**Abort if dirty.** Uncommitted changes would be lost. Tell the user to commit or stash first.

## Upgrade Steps

### 1. Upgrade CLI

```bash
uv tool install specify-cli --force --from git+https://github.com/github/spec-kit.git
```

### 2. Find the merge base

Identify the commit that first installed Spec Kit (the original `specify init`):

```bash
git log --oneline --diff-filter=A -- .specify/templates/spec-template.md
```

This commit serves as the **base** for 3-way merges.

### 3. Extract three versions

```bash
mkdir -p /tmp/speckit-merge/{base,ours,theirs,result}
BASE_COMMIT=<commit from step 2>
```

For each affected file:

```bash
# BASE: original spec-kit install
git show $BASE_COMMIT:<file> > /tmp/speckit-merge/base/<name>

# OURS: current HEAD (user's customizations)
cp <file> /tmp/speckit-merge/ours/<name>
```

Then run init to get upstream versions:

```bash
specify init --here --force --ai claude
```

Copy each overwritten file to `theirs/`, then immediately restore:

```bash
# THEIRS: new upstream
cp <file> /tmp/speckit-merge/theirs/<name>

# Restore user's versions
git checkout HEAD -- .specify/ .claude/skills/speckit-* .claude/commands/speckit.analyze.md .claude/commands/speckit.checklist.md .claude/commands/speckit.clarify.md .claude/commands/speckit.constitution.md .claude/commands/speckit.implement.md .claude/commands/speckit.plan.md .claude/commands/speckit.specify.md .claude/commands/speckit.tasks.md
```

Note: New files from upstream (not in git yet) cannot be `git checkout`-ed — leave those in place as new additions.

### 4. Three-way merge

For each file that exists in all three versions:

```bash
cp /tmp/speckit-merge/ours/<name> /tmp/speckit-merge/result/<name>
git merge-file /tmp/speckit-merge/result/<name> /tmp/speckit-merge/base/<name> /tmp/speckit-merge/theirs/<name>
```

- Exit code 0 = clean merge
- Exit code >0 = conflicts (number = count of conflict markers)

### 5. Resolve conflicts

For files with conflicts, read all three versions (ours, theirs, result with markers) and resolve:

- **Keep ALL user additions** (anything in "ours" not in base)
- **Accept upstream improvements** (new capabilities, better defaults)
- **When both sides changed the same area**: prefer user's content but integrate upstream additions

### 6. Review relevance

For ALL merged files (clean and conflicted), verify user's additions are still relevant:

- Did upstream add the same feature differently?
- Did upstream remove something the user's additions depend on?
- Are there redundancies between user additions and upstream changes?

Report findings to the user before applying.

### 7. Apply and verify

```bash
# Copy merged results to working tree
cp /tmp/speckit-merge/result/<name> <original-path>

# Verify
specify check

# Show final diff
git diff --stat
```

### 8. Cleanup

```bash
rm -rf /tmp/speckit-merge
```

## Common Issues

| Issue | Fix |
|-------|-----|
| `specify: command not found` | `uv tool install specify-cli --from git+https://github.com/github/spec-kit.git` |
| Constitution/research library overwritten | `git checkout HEAD -- .specify/memory/constitution.md .specify/memory/research-library.md` |
| New upstream files can't be git-checkout'd | Expected — these are additions, leave them |
| Dirty working tree | Commit or stash first, then retry |
| `read-only variable: status` in merge loop | Use `exitcode` instead of `status` as variable name (zsh reserves `status`) |
