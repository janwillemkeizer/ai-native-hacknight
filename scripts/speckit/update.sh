#!/usr/bin/env bash
set -euo pipefail

REF=""
DRY_RUN=false
UPSTREAM_URL="https://github.com/github/spec-kit.git"
PREFIX="vendor/spec-kit"

usage() {
  cat <<'USAGE'
Usage:
  scripts/speckit/update.sh --ref <ref>
  scripts/speckit/update.sh --dry-run --ref <ref>

Updates the vendored upstream Spec Kit subtree, refreshes generated runtime files,
and re-applies the project adapter layer.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --ref)
      REF="${2:-}"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    *)
      echo "ERROR: Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -z "$REF" ]]; then
  echo "ERROR: --ref is required" >&2
  usage >&2
  exit 2
fi

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

copy_upstream_runtime() {
  cp "$PREFIX/scripts/bash/common.sh" .specify/scripts/bash/common.sh
  cp "$PREFIX/scripts/bash/check-prerequisites.sh" .specify/scripts/bash/check-prerequisites.sh
  cp "$PREFIX/scripts/bash/create-new-feature.sh" .specify/scripts/bash/create-new-feature.sh
  cp "$PREFIX/scripts/bash/setup-plan.sh" .specify/scripts/bash/setup-plan.sh
  cp "$PREFIX/scripts/bash/setup-tasks.sh" .specify/scripts/bash/setup-tasks.sh

  cp "$PREFIX/templates/checklist-template.md" .specify/templates/checklist-template.md
  cp "$PREFIX/templates/constitution-template.md" .specify/templates/constitution-template.md
  cp "$PREFIX/templates/plan-template.md" .specify/templates/plan-template.md
  cp "$PREFIX/templates/spec-template.md" .specify/templates/spec-template.md
  cp "$PREFIX/templates/tasks-template.md" .specify/templates/tasks-template.md

  for command in analyze checklist clarify constitution implement plan specify tasks taskstoissues; do
    cp "$PREFIX/templates/commands/${command}.md" ".claude/commands/speckit.${command}.md"
  done

  chmod +x .specify/scripts/bash/*.sh
}

append_project_command_addenda() {
  for command_path in .specify/presets/app-workflow/commands/speckit.*.md; do
    [[ -f "$command_path" ]] || continue
    command_file="$(basename "$command_path")"
    target=".claude/commands/$command_file"
    [[ -f "$target" ]] || continue
    {
      printf '\n\n<!-- app-workflow addendum -->\n\n'
      sed '/^---$/,/^---$/d' "$command_path"
    } >> "$target"
  done
}

sanitize_project_commands() {
  local specify_command=".claude/commands/speckit.specify.md"
  local tasks_command=".claude/commands/speckit.tasks.md"
  local implement_command=".claude/commands/speckit.implement.md"

  if [[ -f "$specify_command" ]]; then
    perl -0pi -e '
      s/Specs live under the default `specs\/` directory unless the user explicitly provides `SPECIFY_FEATURE_DIRECTORY`\./Specs live under `.specify\/project\/policy.yml` `specs.feature_root` (`docs\/features`) unless the user explicitly provides `SPECIFY_FEATURE_DIRECTORY`./g;
      s/Otherwise, auto-generate it under `specs\/`:/Otherwise, auto-generate it under the configured feature root:/g;
      s/next available 3-digit number after scanning existing directories in `specs\/`/next available 3-digit number after scanning existing directories in the configured feature root/g;
      s/Set `SPECIFY_FEATURE_DIRECTORY` to `specs\/<directory-name>`/Set `SPECIFY_FEATURE_DIRECTORY` to `docs\/features\/<directory-name>` for this project/g;
      s/for example, `specs\/003-user-auth`/for example, `docs\/features\/003-user-auth`/g;
    ' "$specify_command"
  fi

  if [[ -f "$tasks_command" ]]; then
    perl -0pi -e '
      s/Create parallel execution examples per user story/Create review checkpoint and call-site coverage notes per user story/g;
      s/Parallel execution examples per story/Sequential execution notes per story/g;
      s/Parallel opportunities identified/Review gates and call-site coverage identified/g;
      s/\*\*Tests are OPTIONAL\*\*: Only generate test tasks if explicitly requested in the feature specification or if user requests TDD approach\./**Unit tests are REQUIRED for behavior changes**: Generate backend and\/or frontend unit test tasks whenever the feature changes executable behavior./g;
      s/\n3\. \*\*\[P\] marker\*\*: Include ONLY if task is parallelizable \(different files, no dependencies on incomplete tasks\)//g;
      s/\[P\] //g;
      s/If tests requested:/If behavior changes:/g;
    ' "$tasks_command"
  fi

  if [[ -f "$implement_command" ]]; then
    perl -0pi -e '
      s/Sequential vs parallel execution rules/Sequential execution and review checkpoint rules/g;
      s/, parallel markers \[P\]//g;
      s/\*\*Respect dependencies\*\*: Run sequential tasks in order, parallel tasks \[P\] can run together\s*/**Sequential execution**: Run tasks in order as defined in tasks.md unless a human explicitly chooses otherwise/g;
      s/\n\s*- Halt execution if any non-parallel task fails\n\s*- For parallel tasks \[P\], continue with successful tasks, report failed ones/\n   - Halt execution if any task fails/g;
    ' "$implement_command"
  fi
}

apply_feature_root_policy() {
  local common_script=".specify/scripts/bash/common.sh"
  local create_script=".specify/scripts/bash/create-new-feature.sh"
  local plan_template=".specify/presets/app-workflow/templates/plan-template.md"
  local tasks_template=".specify/presets/app-workflow/templates/tasks-template.md"

  if [[ -f "$common_script" ]] && ! grep -q '^get_feature_root()' "$common_script"; then
    cat >> "$common_script" <<'FEATURE_ROOT'

get_feature_root() {
    local repo_root="${1:-$(get_repo_root)}"
    local policy_file="$repo_root/.specify/project/policy.yml"
    local feature_root=""

    if [[ -f "$policy_file" ]]; then
        feature_root=$(awk '
            /^[[:space:]]*specs:[[:space:]]*$/ { in_specs = 1; next }
            in_specs && /^[^[:space:]][^:]*:/ { in_specs = 0 }
            in_specs && /^[[:space:]]*feature_root:[[:space:]]*/ {
                sub(/^[[:space:]]*feature_root:[[:space:]]*/, "")
                gsub(/^"|"$/, "")
                print
                exit
            }
        ' "$policy_file")
    fi

    [[ -n "$feature_root" ]] || feature_root="specs"
    [[ "$feature_root" != /* ]] && feature_root="$repo_root/$feature_root"
    printf '%s\n' "$feature_root"
}
FEATURE_ROOT
  fi

  if [[ -f "$common_script" ]]; then
    perl -0pi -e '
      s/local specs_dir="\$repo_root\/specs"/local specs_dir\n    specs_dir="\$(get_feature_root "\$repo_root")"/g;
      s/# Search for directories in specs\/ that start with this prefix/# Search for directories in the configured feature root that start with this prefix/g;
    ' "$common_script"
  fi

  if [[ -f "$create_script" ]]; then
    perl -0pi -e 's/SPECS_DIR="\$REPO_ROOT\/specs"/SPECS_DIR="\$(get_feature_root "\$REPO_ROOT")"/g' "$create_script"
  fi

  if [[ -f "$plan_template" ]]; then
    perl -0pi -e '
      s{/specs/\[###-feature-name\]/spec\.md}{/docs/features/[###-feature-name]/spec.md}g;
      s{specs/\[###-feature\]/}{docs/features/[###-feature]/}g;
    ' "$plan_template"
  fi

  if [[ -f "$tasks_template" ]]; then
    perl -0pi -e 's{/specs/\[###-feature-name\]/}{/docs/features/[###-feature-name]/}g' "$tasks_template"
  fi
}

compose_project_templates() {
  cat "$PREFIX/templates/plan-template.md" \
    .specify/presets/app-workflow/templates/plan-template.addendum.md \
    > .specify/presets/app-workflow/templates/plan-template.md
  cat "$PREFIX/templates/tasks-template.md" \
    .specify/presets/app-workflow/templates/tasks-template.addendum.md \
    > .specify/presets/app-workflow/templates/tasks-template.md
}

sanitize_app_workflow_tasks_template() {
  local template=".specify/presets/app-workflow/templates/tasks-template.md"
  [[ -f "$template" ]] || return 0

  perl -0pi -e '
    s/\*\*Tests\*\*: The examples below include test tasks\. Tests are OPTIONAL - only include them if explicitly requested in the feature specification\./**Tests**: Unit tests are required for behavior changes. E2E tests are generated only when `spec.md` defines a SPOF journey./g;
    s/## Format: `\[ID\] \[P\?\] \[Story\] Description`/## Format: `[ID] [Story] Description`/g;
    s/\n- \*\*\[P\]\*\*: Can run in parallel \(different files, no dependencies\)//g;
    s/### Tests for User Story ([0-9]+) \(OPTIONAL - only if tests requested\) [^\n]*/### Tests for User Story $1 (required for behavior changes)/g;
    s/Additional unit tests \(if requested\)/Additional unit tests/g;
    s/User stories can then proceed in parallel \(if staffed\)\n  - Or sequentially in priority order \(P1 → P2 → P3\)/User stories proceed sequentially in priority order (P1 -> P2 -> P3) unless a human explicitly replans the work/g;
    s/\n### Parallel Opportunities\n\n.*?\n---\n\n## Parallel Example: User Story 1\n\n```bash\n.*?```\n\n---\n/\n### Sequential Project Workflow\n\n- Execute tasks in task ID order unless a human explicitly replans the work.\n- Keep each story independently testable before moving to the next story.\n- Add a review checkpoint before crossing into the next story phase.\n\n---\n/s;
    s/\n### Parallel Team Strategy\n\nWith multiple developers:\n\n.*?\n---\n/\n---\n/s;
    s/\[P\] //g;
    s/\n- tasks = different files, no dependencies\n/\n/g;
    s/- Do not use `\[P\]` parallel markers by default\./- Do not add parallel execution markers by default./g;
  ' "$template"
}

resolve_remote_ref() {
  local tmp
  tmp="$(mktemp)"
  if git ls-remote --exit-code "$UPSTREAM_URL" "$REF" >"$tmp" 2>/dev/null; then
    awk 'NR == 1 { print $1 }' "$tmp"
    rm -f "$tmp"
  elif [[ "$REF" =~ ^[0-9a-fA-F]{40}$ ]]; then
    rm -f "$tmp"
    printf '%s\n' "$REF"
  else
    rm -f "$tmp"
    echo "ERROR: Unable to resolve upstream Spec Kit ref '$REF' from $UPSTREAM_URL" >&2
    exit 1
  fi
}

run_dry_run_simulation() {
  local tmp
  tmp="$(mktemp -d)"

  if ! (
    set -euo pipefail

    mkdir -p "$tmp/repo" "$tmp/upstream"
    cp -R .claude .specify scripts "$tmp/repo/"

    git init -q "$tmp/repo"
    git init -q "$tmp/upstream"
    git -C "$tmp/upstream" fetch --depth 1 "$UPSTREAM_URL" "$REF" >/dev/null
    git -C "$tmp/upstream" checkout -q --detach FETCH_HEAD

    mkdir -p "$tmp/repo/$(dirname "$PREFIX")"
    cp -R "$tmp/upstream" "$tmp/repo/$PREFIX"
    rm -rf "$tmp/repo/$PREFIX/.git"

    cd "$tmp/repo"
    copy_upstream_runtime
    compose_project_templates
    append_project_command_addenda
    apply_feature_root_policy
    sanitize_app_workflow_tasks_template
    sanitize_project_commands
    scripts/speckit/validate.sh >/tmp/speckit-dry-run-validate.$$
  ); then
    cat /tmp/speckit-dry-run-validate.$$ 2>/dev/null || true
    rm -f /tmp/speckit-dry-run-validate.$$
    rm -rf "$tmp"
    return 1
  fi

  rm -f /tmp/speckit-dry-run-validate.$$
  rm -rf "$tmp"
}

run_subtree_conflict_check() {
  local tmp worktree output

  if [[ ! -d "$PREFIX" ]]; then
    echo "Dry run: $PREFIX does not exist yet; subtree conflict check skipped for initial import."
    return 0
  fi

  tmp="$(mktemp -d)"
  worktree="$tmp/worktree"
  output="$tmp/subtree-pull.out"

  if ! git worktree add --quiet --detach "$worktree" HEAD >/dev/null 2>&1; then
    rm -rf "$tmp"
    echo "ERROR: Unable to create temporary worktree for subtree conflict check." >&2
    return 1
  fi

  if ! git -C "$worktree" subtree pull --prefix="$PREFIX" "$UPSTREAM_URL" "$REF" --squash \
    -m "Dry-run Spec Kit subtree update" >"$output" 2>&1; then
    cat "$output" >&2
    git worktree remove --force "$worktree" >/dev/null 2>&1 || true
    rm -rf "$tmp"
    return 1
  fi

  git worktree remove --force "$worktree" >/dev/null 2>&1 || true
  rm -rf "$tmp"
}

if [[ "$DRY_RUN" == true ]]; then
  UPSTREAM_COMMIT="$(resolve_remote_ref)"
  echo "Dry run: resolved $UPSTREAM_URL ref '$REF' to $UPSTREAM_COMMIT."
  echo "Dry run: would update $PREFIX from $UPSTREAM_URL ref '$REF'."
  echo "Dry run: would refresh upstream runtime files and append app-workflow command addenda."
  echo "Dry run: would rebuild and sanitize full app-workflow replacement templates from upstream plus addenda."
  echo "Dry run: would leave .specify/memory/constitution.md untouched."
  run_subtree_conflict_check
  echo "Dry run: subtree merge simulation passed."
  run_dry_run_simulation
  echo "Dry run: isolated adapter rebuild and validation passed."
  scripts/speckit/validate.sh
  exit 0
fi

if [[ ! -d "$PREFIX" ]]; then
  git subtree add --prefix="$PREFIX" "$UPSTREAM_URL" "$REF" --squash
else
  git subtree pull --prefix="$PREFIX" "$UPSTREAM_URL" "$REF" --squash
fi

UPSTREAM_COMMIT="$(resolve_remote_ref)"
cat > .specify/spec-kit.lock <<LOCK
upstream: $UPSTREAM_URL
ref: $REF
commit: $UPSTREAM_COMMIT
vendor_path: $PREFIX
updated: $(date +%F)
LOCK

copy_upstream_runtime
compose_project_templates
append_project_command_addenda
apply_feature_root_policy
sanitize_app_workflow_tasks_template
sanitize_project_commands

echo "Review item: inspect upstream constitution-template.md changes manually; .specify/memory/constitution.md was not overwritten."
scripts/speckit/validate.sh
