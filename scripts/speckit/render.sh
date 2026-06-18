#!/usr/bin/env bash
#
# Single-source renderer for the App Workflow Addendum / policy blocks.
#
# Each governed block lives in ONE canonical fragment and is injected into
# every consuming file between matching markers:
#   <!-- BEGIN app-workflow:<id> -->  ...  <!-- END app-workflow:<id> -->
# render.sh replaces the marked region with the fragment verbatim (idempotent).
# render.sh --check re-renders to a temp copy and diffs; non-zero on drift.
#
# It NEVER touches anything outside the markers, so upstream-owned command and
# template heads are preserved. Reimplementing the update-speckit merge engine
# is explicitly out of scope.
#
# Usage:
#   render.sh           write rendered blocks into the targets
#   render.sh --check   exit 1 (and print a diff) if any target is out of date

set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

check_mode=0
[ "${1:-}" = "--check" ] && check_mode=1

# Render map: each line is "<fragment>::<target>". The marker id is read from
# the fragment's BEGIN line, so one fragment can fan out to many targets.
RENDER_MAP="$(cat <<'MAP'
.specify/presets/app-workflow/addenda/specify.md::.claude/commands/speckit.specify.md
.specify/presets/app-workflow/addenda/specify.md::.claude/skills/speckit-specify/SKILL.md
.specify/presets/app-workflow/addenda/plan.md::.claude/commands/speckit.plan.md
.specify/presets/app-workflow/addenda/plan.md::.claude/skills/speckit-plan/SKILL.md
.specify/presets/app-workflow/addenda/tasks.md::.claude/commands/speckit.tasks.md
.specify/presets/app-workflow/addenda/tasks.md::.claude/skills/speckit-tasks/SKILL.md
.specify/presets/app-workflow/addenda/implement.md::.claude/commands/speckit.implement.md
.specify/presets/app-workflow/addenda/implement.md::.claude/skills/speckit-implement/SKILL.md
.specify/presets/app-workflow/templates/plan-template.addendum.md::.specify/presets/app-workflow/templates/plan-template.md
.specify/presets/app-workflow/templates/tasks-template.addendum.md::.specify/presets/app-workflow/templates/tasks-template.md
MAP
)"

marker_id() { sed -n 's/.*BEGIN app-workflow:\([A-Za-z0-9_-]*\).*/\1/p' "$1" | head -1; }

# Emit the marked region [BEGIN id .. END id] in $target replaced by $fragment
# (which carries its own BEGIN/END marker lines). Fails loudly if markers are
# absent — markers are seeded once, by hand, never auto-inserted.
render_one() {
  local fragment="$1" target="$2" id
  id="$(marker_id "$fragment")"
  [ -n "$id" ] || { echo "render: no marker id in $fragment" >&2; return 1; }
  if ! grep -q "BEGIN app-workflow:${id}" "$target"; then
    echo "render: target $target is missing markers for '${id}'" >&2
    return 1
  fi
  awk -v id="$id" -v frag="$fragment" '
    $0 ~ ("BEGIN app-workflow:" id) {
      while ((getline line < frag) > 0) print line
      close(frag)
      skip = 1
      next
    }
    $0 ~ ("END app-workflow:" id) { skip = 0; next }
    !skip { print }
  ' "$target"
}

status=0
while IFS= read -r row; do
  [ -n "$row" ] || continue
  fragment="${row%%::*}"
  target="${row##*::}"
  new="$(render_one "$fragment" "$target")"
  if [ "$check_mode" -eq 1 ]; then
    if ! diff -u "$target" <(printf '%s\n' "$new") >/dev/null; then
      echo "DRIFT: $target is out of date vs $fragment" >&2
      diff -u "$target" <(printf '%s\n' "$new") >&2 || true
      status=1
    fi
  else
    printf '%s\n' "$new" > "$target"
  fi
done <<< "$RENDER_MAP"

exit "$status"
