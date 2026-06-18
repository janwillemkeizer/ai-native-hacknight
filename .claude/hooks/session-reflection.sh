#!/usr/bin/env bash
#
# Session reflection gate (Stop event).
#
# After EVERY other Spec Kit / task gate is clean (no pending review, no skipped
# tasks, no plan-discipline violation) AND there is substantive committed work on
# this branch that has not yet been reflected on, this hook blocks the Stop once
# to require a short, honest retrospective:
#
#   - what went wrong + the root cause, and a DURABLE prevention (hook / CLAUDE.md
#     / reference doc / Spec Kit policy / memory) — applied now when cheap;
#   - what genuinely went well, and how to make it the default;
#   - one harness/workflow improvement worth making.
#
# The retrospective is journaled under docs/reflections/. The gate is released by
# writing the current work HEAD into the gitignored marker
# .claude/state/last-reflected-commit. Reflection-only commits (touching just
# docs/reflections/) never re-trigger the gate, so it does not loop.
#
# Exits 0 unconditionally on any internal problem — the gate must never wedge a
# turn over a missing tool or a non-git checkout.

set -u

event="${1:-stop}"
[ "$event" = "stop" ] || exit 0

input="$(cat 2>/dev/null || true)"
command -v git >/dev/null 2>&1 || exit 0
command -v jq  >/dev/null 2>&1 || exit 0

# Loop guard: if Claude is already continuing because a stop hook fired this
# chain, do not re-block.
stop_active="$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null || echo false)"
[ "$stop_active" = "true" ] && exit 0

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null)"
[ -n "${repo_root:-}" ] || exit 0

# Reflect only AFTER all pending work is clean: if any sibling Spec Kit / task
# gate would block this Stop, stay silent and let it speak first.
for sib in check-code-review-checkpoint check-no-skipped-tasks check-plan-discipline; do
  sib_path="$script_dir/$sib.sh"
  [ -f "$sib_path" ] || continue
  sib_out="$(printf '%s' "$input" | bash "$sib_path" stop 2>/dev/null || true)"
  if printf '%s' "$sib_out" | jq -e 'select(.decision=="block")' >/dev/null 2>&1; then
    exit 0
  fi
done

head="$(git -C "$repo_root" rev-parse HEAD 2>/dev/null)" || exit 0
marker="$repo_root/.claude/state/last-reflected-commit"
last="$(cat "$marker" 2>/dev/null || true)"

# Commit range to inspect for substantive (non-reflection) work.
if [ -n "$last" ] && git -C "$repo_root" cat-file -e "${last}^{commit}" 2>/dev/null; then
  range="${last}..HEAD"
else
  base="$(git -C "$repo_root" merge-base HEAD main 2>/dev/null || true)"
  [ -n "$base" ] || exit 0          # no baseline -> stay silent
  [ "$base" = "$head" ] && exit 0   # on/at main, no branch work
  range="${base}..HEAD"
fi

# Substantive commits = those touching anything other than the reflection journal.
subst="$(git -C "$repo_root" log --format=%h "$range" -- . ':!docs/reflections' 2>/dev/null || true)"
[ -n "$subst" ] || exit 0
count="$(printf '%s\n' "$subst" | grep -c .)"

# Per-commit summary + harness-tail classification (docs/reference, ops/scripts only).
commit_lines=""
harness_only=1
while IFS= read -r sha; do
  [ -n "$sha" ] || continue
  subj="$(git -C "$repo_root" log -1 --format=%s "$sha" 2>/dev/null || echo "?")"
  commit_lines="${commit_lines}
  • ${sha} ${subj}"
  other_paths="$(git -C "$repo_root" diff-tree --no-commit-id --name-only -r "$sha" 2>/dev/null \
    | grep -Ev '^(docs/reflections/|docs/reference/|ops/scripts/)' || true)"
  if [ -n "$other_paths" ]; then
    harness_only=0
  fi
done <<EOF
$subst
EOF

marker_hint=""
if [ -n "$last" ]; then
  marker_hint="

Marker discipline: last-reflected-commit is ${last:0:12}…; branch HEAD is ${head:0:12}….
After the reflection-only commit, set the marker to the last substantive commit in this batch
(typically \`git rev-parse HEAD\` immediately before that commit — not an earlier SHA)."
  if [ "$harness_only" -eq 1 ]; then
    marker_hint="${marker_hint}

Harness-tail batch: all ${count} unreflected commit(s) touch only docs/reference/ or ops/scripts/.
A short addendum noting the harness tail is enough — no second full retro for feature work."
  fi
fi

reminder="Session reflection checkpoint — all task/review gates are clean and there are ${count} unreflected commit(s) on this branch.
Unreflected commits:${commit_lines}
${marker_hint}

Before ending the turn, pause and run a short, honest retrospective. Append a dated entry to docs/reflections/ (see docs/reflections/README.md for the template), covering:

  1. WHAT WENT WRONG — anything that cost time, needed a redo, or nearly shipped a defect. Name the ROOT cause, not the symptom. Each bullet MUST end with a disposed Prevention::
       Prevention: <hook | CLAUDE.md/docs rule | Spec Kit policy | memory>  [applied]  (or [follow-up: <tracker>] / [accepted: <why no durable fix>])
     Prefer the highest cheap enforcement on the ladder; apply it now when cheap.
  2. WHAT WENT WELL — what genuinely worked. Each bullet MUST name the standing mechanism that keeps it the default:
       Keep: <existing rule/hook it reinforces>   (or Promote: <new artifact to add>)
     Praise with no mechanism enforces nothing.
  3. HARNESS — every workflow/harness improvement worth making (at least one; list all, don't cap yourself).

Be specific. 'Nothing went wrong' is almost never true; omit a section only if it truly does not apply rather than padding it. check-reflection-actionable.sh will block until every wrong/well bullet is disposed — that gate is the point: a retro changes behaviour only when each item is enforced or tracked, not merely written.

Release this gate when done by recording the current work HEAD in the gitignored marker:
  mkdir -p .claude/state && printf '%s' \"${head}\" > .claude/state/last-reflected-commit
then commit the reflection (plus any fixes). The gate ignores reflection-only commits, so it will not re-fire for this same work."

# Surface OPEN follow-ups from past reflections so deferred work reappears here —
# the reflection checkpoint is the one moment that cannot be skipped, so debt
# confronted here cannot rot silently in a dated file. Open items live above the
# "## Done" heading in the ledger as "- [ ]" lines.
followups="$repo_root/docs/reflections/FOLLOWUPS.md"
if [ -f "$followups" ]; then
  open_items="$(awk '/^## Done/{exit} /^- \[ \]/{print}' "$followups")"
  if [ -n "$open_items" ]; then
    open_count="$(printf '%s\n' "$open_items" | grep -c .)"
    reminder="$reminder

── ${open_count} OPEN follow-up(s) from past reflections (docs/reflections/FOLLOWUPS.md) ──
$open_items

These are surfaced every checkpoint until cleared. Before logging NEW follow-ups, dispose each open one: do it now and flip it to '- [x]' with what you did, or re-defer it explicitly (leave it '- [ ]'). Adding more without clearing these is exactly the rot this surfacing exists to stop."
  fi
fi

printf '%s' "$reminder" | jq -Rs '{decision:"block", reason:.}'
exit 0
