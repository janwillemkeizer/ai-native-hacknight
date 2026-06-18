#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

failures=0
warnings=0

pass() { printf 'PASS: %s\n' "$1"; }
warn() { printf 'WARN: %s\n' "$1"; warnings=$((warnings + 1)); }
fail() { printf 'FAIL: %s\n' "$1"; failures=$((failures + 1)); }

contains() {
  local file="$1"
  local pattern="$2"
  [[ -f "$file" ]] && grep -Eq "$pattern" "$file"
}

not_contains() {
  local file="$1"
  local pattern="$2"
  [[ -f "$file" ]] && ! grep -Eq "$pattern" "$file"
}

require_file() {
  [[ -f "$1" ]] && pass "$1 exists" || fail "$1 is missing"
}

require_dir() {
  [[ -d "$1" ]] && pass "$1 exists" || fail "$1 is missing"
}

require_file vendor/spec-kit/templates/commands/plan.md
require_file .specify/spec-kit.lock
require_file .specify/project/policy.yml
require_file .specify/project/constitution-enforcement.yml
require_dir .specify/presets/app-workflow
require_dir .specify/extensions/app-policy
require_file .specify/extensions/.registry
require_file .specify/scripts/bash/setup-tasks.sh
require_file scripts/constitution/enforce.sh
require_file .claude/commands/speckit.app-policy.validate.md
require_file .claude/commands/speckit.app-policy.update.md

if contains .specify/project/policy.yml 'coordinator_frontend: "cdk-lucide-tokens"'; then
  pass "policy.yml defines the coordinator frontend design system"
else
  fail "policy.yml does not define the coordinator frontend design system"
fi

if contains .specify/project/policy.yml 'feature_root: "docs/features"'; then
  pass "policy.yml defines docs/features as the feature root"
else
  fail "policy.yml does not define docs/features as the feature root"
fi

if not_contains .specify/memory/constitution.md 'Angular Material Design Consistency|MUST use Angular Material components'; then
  pass "constitution no longer mandates Angular Material as the default"
else
  fail "constitution still mandates Angular Material as the default"
fi

if contains .specify/memory/constitution.md 'Application Design System Consistency'; then
  pass "constitution contains the updated application design-system principle"
else
  fail "constitution is missing the updated application design-system principle"
fi

angular_material_pattern='Angular Material|@angular/material|angular_material|/angular/material|material_angular|\bMat[A-Z]|mat-[a-z]|mat[A-Z]'
angular_material_files=(
  CLAUDE.md
  .specify/project/policy.yml
  .specify/memory/constitution.md
  .specify/memory/research-library.md
  .claude/skills/speckit-plan/SKILL.md
  .claude/skills/css-review/SKILL.md
  .claude/skills/css-review/references/angular.md
  .claude/skills/css-review/references/lessons.md
  .claude/skills/css-review/references/improved-components.md
  .specify/presets/app-workflow/commands/speckit.plan.md
  .specify/presets/app-workflow/templates/plan-template.md
  .specify/presets/app-workflow/templates/plan-template.addendum.md
  .claude/commands/speckit.plan.md
)

# Prohibition lines ("No Angular Material", restricted-import messages) are the
# policy itself, not a violation of it — filter them before judging.
angular_material_prohibitions='No Angular Material|in plaats van Angular Material|blocks the import'
if grep -En "$angular_material_pattern" "${angular_material_files[@]}" 2>/dev/null \
  | grep -Ev "$angular_material_prohibitions" >/tmp/speckit-angular-material.$$; then
  fail "active instructions or research library still reference Angular Material"
  sed 's/^/  /' /tmp/speckit-angular-material.$$
else
  pass "active instructions and research library do not reference Angular Material"
fi
rm -f /tmp/speckit-angular-material.$$

if contains .specify/memory/constitution.md 'context7' \
  && not_contains .specify/memory/constitution.md 'ref, context7|context7, ref|ref or `context7`|`ref` or|tools \\(ref, context7\\)|Use `ref`'; then
  pass "constitution uses context7 without ref research fallback"
else
  fail "constitution still references ref for framework research"
fi

if [[ -f .claude/skills/speckit-plan/SKILL.md ]]; then
  if contains .claude/skills/speckit-plan/SKILL.md 'mcp__context7__resolve-library-id' \
    && not_contains .claude/skills/speckit-plan/SKILL.md 'mcp__Ref|ref_search_documentation|ref_read_url'; then
    pass "speckit-plan skill uses context7 without ref tools"
  else
    fail "speckit-plan skill still references ref tools"
  fi

  if contains .claude/skills/speckit-plan/SKILL.md 'Skill\(frontend-design:frontend-design\)' \
    && contains .claude/skills/speckit-plan/SKILL.md 'MANDATORY for features with UI components' \
    && contains .claude/skills/speckit-plan/SKILL.md 'BEFORE writing ui-design\.md'; then
    pass "speckit-plan skill requires frontend-design for UI changes"
  else
    fail "speckit-plan skill does not require frontend-design for UI changes"
  fi
fi

if contains .specify/scripts/bash/common.sh 'resolve_template' && contains .specify/scripts/bash/common.sh 'feature.json'; then
  pass "Spec Kit common.sh includes upstream template and feature-directory resolution"
else
  fail "Spec Kit common.sh appears to be missing upstream resolution support"
fi

if contains .specify/scripts/bash/common.sh 'get_feature_root' \
  && contains .specify/scripts/bash/create-new-feature.sh 'get_feature_root'; then
  pass "Spec Kit scripts read the project feature root"
else
  fail "Spec Kit scripts do not read the project feature root"
fi

if contains .claude/commands/speckit.specify.md 'docs/features' \
  && not_contains .claude/commands/speckit.specify.md 'default `specs/` directory'; then
  pass "speckit.specify command defaults to docs/features"
else
  fail "speckit.specify command does not default to docs/features"
fi

if not_contains .specify/presets/app-workflow/templates/plan-template.md '/specs/' \
  && not_contains .specify/presets/app-workflow/templates/tasks-template.md '/specs/'; then
  pass "app-workflow templates no longer describe /specs as the project feature root"
else
  fail "app-workflow templates still describe /specs as the project feature root"
fi

if grep -R -E 'app-workflow|cdk-lucide-tokens|Application Design System' .specify/scripts/bash >/dev/null 2>&1; then
  fail "project policy leaked into upstream runtime scripts"
else
  pass "upstream runtime scripts do not contain project policy"
fi

# Addendum/policy block CONTENT (command/skill/template) is single-sourced in
# .specify/presets/app-workflow/addenda/ and .../templates/*-template.addendum.md
# and injected by render.sh. The render --check below replaces the ~25 per-line
# content greps that used to live here (addendum presence, skill validate.sh
# lines, unit-test policy, Touched-File Health Audit, extract-first, the
# pattern-accretion reviewer check). Only structural checks remain.

for command in specify plan tasks implement; do
  if contains .specify/presets/.registry "\"speckit\\.${command}\""; then
    pass "app-workflow registry tracks speckit.${command} command override"
  else
    fail "app-workflow registry does not track speckit.${command} command override"
  fi
done

if contains .claude/hooks/check-code-review-checkpoint.sh 'common.sh' && contains .claude/hooks/check-code-review-checkpoint.sh 'get_feature_paths'; then
  pass "review hook uses shared Spec Kit feature resolution"
else
  fail "review hook does not use shared Spec Kit feature resolution"
fi

if grep -F '[xX]' .claude/hooks/check-code-review-checkpoint.sh >/dev/null 2>&1; then
  pass "review hook accepts lowercase and uppercase completed checkboxes"
else
  fail "review hook does not accept both [x] and [X]"
fi

if not_contains .claude/hooks/check-code-review-checkpoint.sh 'specs/\\$branch/tasks\\.md'; then
  pass 'review hook no longer hardcodes specs/$branch/tasks.md'
else
  fail "review hook still hardcodes specs/$branch/tasks.md"
fi

if contains .specify/extensions.yml 'speckit.app-policy.validate' \
  && contains .specify/extensions/app-policy/extension.yml 'speckit.app-policy.validate' \
  && contains .specify/extensions/.registry '"app-policy"'; then
  pass "app-policy hooks are registered"
else
  fail "app-policy hooks are not registered"
fi

if not_contains .claude/commands/speckit.tasks.md 'Tests are OPTIONAL|OPTIONAL - only if tests requested|\[P\] marker|parallel tasks \[P\]|\[P\]'; then
  pass "task command does not contain upstream optional-test or parallel-marker rules"
else
  fail "task command still contains upstream optional-test or parallel-marker rules"
fi

if not_contains .claude/commands/speckit.implement.md 'parallel tasks \[P\]|parallel markers \[P\]|non-parallel task|\[P\]'; then
  pass "implement command does not contain upstream parallel-marker execution rules"
else
  fail "implement command still contains upstream parallel-marker execution rules"
fi

if not_contains .specify/presets/app-workflow/templates/tasks-template.md 'Tests are OPTIONAL|OPTIONAL - only if tests requested|Parallel Opportunities|Parallel Example|Parallel Team Strategy|\[P\]'; then
  pass "app-workflow tasks template does not contain upstream optional-test or parallel-marker sections"
else
  fail "app-workflow tasks template still contains upstream optional-test or parallel-marker sections"
fi

if contains .specify/project/policy.yml 'code_health'; then
  pass "policy.yml defines code-health policy"
else
  fail "policy.yml does not define code-health policy"
fi

if contains apps/frontend/eslint.config.js 'max-lines' \
  && contains apps/referee-portal/eslint.config.js 'max-lines'; then
  pass "frontend ESLint configs enforce the TS file budget"
else
  fail "frontend ESLint configs do not enforce the TS file budget"
fi

if scripts/speckit/render.sh --check; then
  pass "rendered addendum/policy blocks match their canonical fragments"
else
  fail "addendum/policy blocks are out of date — run scripts/speckit/render.sh"
fi

# One canary substring per fragment: a mangled fragment trips a named check,
# not just the render diff (better failure messages, defence in depth).
canary() { if contains "$1" "$2"; then pass "canary ok: $3"; else fail "canary missing: $3 ($2 not in $1)"; fi; }
canary .claude/commands/speckit.specify.md 'docs/features' 'specify addendum'
canary .claude/commands/speckit.plan.md 'Touched-File Health Audit' 'plan addendum'
canary .claude/commands/speckit.tasks.md 'extract-first' 'tasks addendum'
canary .claude/commands/speckit.implement.md 'verification/' 'implement addendum'
canary .specify/presets/app-workflow/templates/plan-template.md 'Touched-File Health Audit' 'plan template gates'
canary .specify/presets/app-workflow/templates/tasks-template.md 'Pattern-accretion check' 'tasks template rules'

if scripts/constitution/enforce.sh; then
  pass "constitution enforcement checks pass"
else
  fail "constitution enforcement checks failed"
fi

if [[ "$failures" -gt 0 ]]; then
  printf '\nPolicy validation failed: %d failure(s), %d warning(s).\n' "$failures" "$warnings" >&2
  exit 1
fi

printf '\nPolicy validation passed: 0 failures, %d warning(s).\n' "$warnings"
