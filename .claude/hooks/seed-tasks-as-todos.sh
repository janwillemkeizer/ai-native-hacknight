#!/usr/bin/env bash
#
# Spec Kit task -> TaskCreate seeder.
#
# Fires when a Spec Kit implementation run starts, via EITHER trigger:
#   - UserPromptSubmit (arg "prompt"): the submitted prompt matches /speckit.implement.
#   - PostToolUse on the Skill tool (arg "tool"): the agent invoked the
#     `speckit.implement` skill directly (a Skill-tool call does NOT go through
#     UserPromptSubmit, so the prompt trigger alone misses it — feature 187 retro).
#
# Either way it reads the active feature's tasks.md and injects an instruction telling
# the agent to mirror every task into the task tracker via TaskCreate — one task per
# line, in order, with already-checked tasks marked completed. Hooks cannot call
# TaskCreate directly, so we inject context (hookSpecificOutput.additionalContext).
#
# Companion to check-no-skipped-tasks.sh: that one blocks unilateral skips at Stop;
# this one makes the task list visible as live todos from the first turn.
#
# Usage:
#   seed-tasks-as-todos.sh prompt   < hook-stdin   # UserPromptSubmit
#   seed-tasks-as-todos.sh tool     < hook-stdin   # PostToolUse (matcher: Skill)
#
# Exits 0 unconditionally — on any internal failure (missing jq, non-feature branch,
# no tasks.md) it stays invisible rather than disrupting the turn.

set -u

event="${1:-prompt}"
input="$(cat 2>/dev/null || true)"

command -v jq   >/dev/null 2>&1 || exit 0
command -v git  >/dev/null 2>&1 || exit 0
command -v grep >/dev/null 2>&1 || exit 0

# Only fire when an implementation run is actually starting. Resolve the output
# event name so the injected context is tagged for the right hook event.
if [ "$event" = "tool" ]; then
  tool_name="$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null || true)"
  [ "$tool_name" = "Skill" ] || exit 0
  skill="$(printf '%s' "$input" | jq -r '.tool_input.skill // empty' 2>/dev/null || true)"
  [ -n "${skill:-}" ] || exit 0
  printf '%s' "$skill" | grep -iqE 'speckit[._-]?implement' || exit 0
  out_event="PostToolUse"
else
  prompt="$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null || true)"
  [ -n "${prompt:-}" ] || exit 0
  printf '%s' "$prompt" | grep -iqE 'speckit[._-]?implement' || exit 0
  out_event="UserPromptSubmit"
fi

# Resolve the active feature's tasks.md via Spec Kit's own resolver. Silently no-op
# on a non-feature branch with no .specify/feature.json.
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null)"
[ -n "${repo_root:-}" ] || exit 0

common_sh="$repo_root/.specify/scripts/bash/common.sh"
[ -f "$common_sh" ] || exit 0
# shellcheck source=/dev/null
source "$common_sh" 2>/dev/null || exit 0

paths_output="$(get_feature_paths 2>/dev/null)" || exit 0
eval "$paths_output"

tasks_file="${TASKS:-}"
[ -f "$tasks_file" ] || exit 0

# Every checklist task line, whatever its current state ([ ], [x], [/]).
task_lines="$(grep -E '^- \[[ xX/]\] T[0-9]+' "$tasks_file" 2>/dev/null || true)"
[ -n "${task_lines:-}" ] || exit 0

context=$(cat <<EOF_CONTEXT
Spec Kit implementation is starting. Before executing any task, mirror the active
feature's task list into the task tracker (TaskCreate) so progress is trackable:

  - Call TaskCreate once per task line below, in the same order (one task each).
  - Begin each task's subject with its task id (e.g. "T007 ...") so it maps back
    to tasks.md.
  - Seed status from the checkbox: "[x]" or "[/]" tasks are already done; mark
    them completed with TaskUpdate. "[ ]" tasks stay pending.
  - As you work, use TaskUpdate to keep them in sync: set a task in_progress when
    you start it and completed only once its checkbox is genuinely ticked in
    tasks.md.

Tasks from ${tasks_file}:
${task_lines}
EOF_CONTEXT
)

jq -n --arg ctx "$context" --arg ev "$out_event" \
  '{hookSpecificOutput: {hookEventName: $ev, additionalContext: $ctx}}'

exit 0
