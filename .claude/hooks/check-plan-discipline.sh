#!/usr/bin/env bash
#
# Plan-discipline enforcer (docs/reference/PLANNING.md).
#
# Guards the two failure modes distilled from the 2026-06-12 plan post-mortems:
#
#   1. PLAN_NOT_COMMITTED — a docs/superpowers/plans/*.md exists only in the
#      working tree (untracked) but already contains checked [x] boxes: the
#      plan is being executed before it was ever committed, so no
#      pre-execution snapshot will exist in history.
#
#   2. CHECKOFF_WITHOUT_EVIDENCE — three or more checkboxes were flipped to
#      [x] in a plan since the last midnight (commits plus working tree) while
#      the plan contains no `Evidence:` line anywhere: boxes are being
#      bulk-flipped without writing verification evidence back into the plan.
#
# Usage:
#   check-plan-discipline.sh stop   < hook-stdin   (Stop: block the turn end)
#   check-plan-discipline.sh edit   < hook-stdin   (PostToolUse Edit|Write: reminder)
#
# The edit event only fires when the touched file is itself a plan; the stop
# event scans every plan changed since midnight plus untracked plans.
#
# Exits 0 unconditionally — on internal failure we prefer to be invisible
# rather than block Claude over a missing jq or an exotic repo state.

set -u

event="${1:-edit}"
input="$(cat 2>/dev/null || true)"

command -v git >/dev/null 2>&1 || exit 0
command -v jq  >/dev/null 2>&1 || exit 0

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null)"
[ -n "${repo_root:-}" ] || exit 0

plans_rel="docs/superpowers/plans"
plans_dir="$repo_root/$plans_rel"
[ -d "$plans_dir" ] || exit 0

# Diff base: the repo state at last midnight. Falls back to the empty tree
# when every commit is from today (fresh repos), so the diff still works.
base="$(git -C "$repo_root" rev-list -1 --before=midnight HEAD 2>/dev/null | head -1)"
[ -n "$base" ] || base="$(git -C "$repo_root" hash-object -t tree /dev/null 2>/dev/null)"
[ -n "$base" ] || exit 0

# Collect the plan files to inspect.
plans=()
if [ "$event" = "edit" ]; then
  edited="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
  [ -n "$edited" ] || exit 0
  case "$edited" in
    /*) ;;
    *) edited="$repo_root/$edited" ;;
  esac
  case "$edited" in
    "$plans_dir"/*.md) plans=("$edited") ;;
    *) exit 0 ;;
  esac
else
  while IFS= read -r rel; do
    [ -n "$rel" ] && plans+=("$repo_root/$rel")
  done < <(
    {
      git -C "$repo_root" diff --name-only "$base" -- "$plans_rel" 2>/dev/null
      git -C "$repo_root" ls-files --others --exclude-standard -- "$plans_rel" 2>/dev/null
    } | grep -E '\.md$' | sort -u
  )
fi

[ "${#plans[@]}" -gt 0 ] || exit 0

# Minimum newly-checked boxes before the missing-evidence check fires; a
# single-box flip mid-task is fine, a bulk flip without evidence is not.
flip_threshold=3

not_committed=""
no_evidence=""

for plan in "${plans[@]}"; do
  [ -f "$plan" ] || continue
  rel="${plan#"$repo_root"/}"

  if git -C "$repo_root" ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
    flips="$(git -C "$repo_root" diff "$base" -- "$rel" 2>/dev/null \
      | grep -cE '^\+.*- \[[xX]\]' || true)"
  else
    # Untracked: the whole file is "added"; any checked box means the plan is
    # being executed without ever having been committed.
    checked="$(grep -cE '^[ \t]*- \[[xX]\]' "$plan" || true)"
    if [ "${checked:-0}" -gt 0 ]; then
      not_committed="$not_committed  • $rel ($checked checked box(es), never committed)
"
    fi
    flips="${checked:-0}"
  fi

  if [ "${flips:-0}" -ge "$flip_threshold" ] && ! grep -qi 'evidence:' "$plan"; then
    no_evidence="$no_evidence  • $rel ($flips box(es) checked since midnight, no Evidence: line)
"
  fi
done

[ -n "$not_committed$no_evidence" ] || exit 0

reminder="Plan-discipline check failed (docs/reference/PLANNING.md):
"

if [ -n "$not_committed" ]; then
  reminder="$reminder
Plan(s) with checked boxes that were NEVER committed:
$not_committed
A plan must be committed BEFORE the first implementation commit — otherwise no
pre-execution snapshot exists and checkbox flips have zero audit value. Commit
the plan now (with honest check-off state and evidence), and next time commit
it before starting Task 1."
fi

if [ -n "$no_evidence" ]; then
  reminder="$reminder
Plan(s) with bulk check-offs but no evidence written back:
$no_evidence
A flipped [x] is not evidence. Each task close must record what actually
happened: the verification command's real output (test counts, lint result),
a screenshot path, and any deviation from the planned code. Add 'Evidence:'
notes to the plan covering the checked tasks, then continue."
fi

if [ "$event" = "stop" ]; then
  printf '%s' "$reminder" | jq -Rs '{decision: "block", reason: .}'
else
  printf '%s' "$reminder" | jq -Rs '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: .}}'
fi

exit 0
