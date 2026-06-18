#!/usr/bin/env bash
#
# No-skip / no-defer enforcer.
#
# Stop-hook only. Reads the last assistant message from the conversation transcript.
# If it contains a defer / skip-of-verification signal it returns
# {"decision":"block",...} so the harness refuses to let the turn end cleanly. The
# agent then has to either (a) actually do the deferred work, or (b) explicitly
# AskUserQuestion to confirm the skip.
#
# Originally (2026-05-22) this ONLY blocked when an active Spec Kit feature's
# tasks.md still had unchecked boxes. That scoping meant ad-hoc work — ExitPlanMode
# plan files, the TaskCreate tracker — bypassed it entirely, and a real
# verification-skip ("I did not run the manual smoke steps") slipped through on
# 2026-06-15. As of that date the hook fires REGARDLESS of Spec Kit state: the
# defer signal in the message is the gate, and the Spec Kit tasks.md is only an
# optional strengthener that sharpens the reminder when present.
#
# Companion: check-verification-claims.sh catches the narrower, claim-agnostic combo
# of "claimed done WHILE admitting an un-run verification step."
#
# Usage:
#   check-no-skipped-tasks.sh stop      < hook-stdin
#
# Exits 0 on any internal trouble — invisible rather than blocking over missing jq,
# transcript-parse trouble, or a non-Spec-Kit branch.

set -u

event="${1:-stop}"
input="$(cat 2>/dev/null || true)"

# Only act on Stop events.
[ "$event" = "stop" ] || exit 0

# Tools we depend on.
command -v jq   >/dev/null 2>&1 || exit 0
command -v grep >/dev/null 2>&1 || exit 0

# Shared helpers (last-assistant extraction + the un-run-verification regex).
# shellcheck source=/dev/null
source "$(dirname "${BASH_SOURCE[0]}")/lib/last-assistant.sh" 2>/dev/null || exit 0

# Already a Stop-hook reentry? Don't block twice — the user / harness has already
# acknowledged us and chosen to continue.
stop_active="$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null || true)"
[ "$stop_active" = "true" ] && exit 0

transcript_path="$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null || true)"
last_assistant="$(hook_last_assistant_text "$transcript_path")"
[ -n "${last_assistant:-}" ] || exit 0

# --- Defer signal ------------------------------------------------------------------
# Two flavours, OR'd together. Case-insensitive. The override path is always "ask the
# user", so over-firing has a clear, cheap remediation.
#
#   defer_vocab        — intent to postpone work ("deferred", "skip for now", follow-up).
#   HOOK_UNRUN_VERIFY  — a verification step admitted as not-run (shared with
#                        check-verification-claims.sh via lib/last-assistant.sh).
defer_vocab='deferred|deferring (it|that|this|t[0-9]+)|defer (for|to a follow-up)|skip (it|that|this|for now)|skipping (it|that|this|for now)|out of scope for now|manual follow-up|left (as )?(a )?follow-up|(left|leave|leaving) (it|that|this) for later|left for later|as a (separate )?follow-up|will address (later|in a follow-up)|wo ?n.?t (run|do) (it|that|this) now|won.?t (run|do) (it|that|this) now'
defer_pattern="($defer_vocab|$HOOK_UNRUN_VERIFY)"

printf '%s' "$last_assistant" | grep -iqE "$defer_pattern" || exit 0
matched_phrase="$(printf '%s' "$last_assistant" | grep -ioE "$defer_pattern" | head -n 1)"

# --- Optional strengthener: active Spec Kit feature with unchecked tasks ------------
# Best-effort. Never abort the hook over Spec Kit resolution trouble.
tasks_file=""
unchecked_count=0
if command -v git >/dev/null 2>&1; then
  script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  repo_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null || true)"
  common_sh="${repo_root:-}/.specify/scripts/bash/common.sh"
  if [ -n "${repo_root:-}" ] && [ -f "$common_sh" ]; then
    # shellcheck source=/dev/null
    if source "$common_sh" 2>/dev/null && paths_output="$(get_feature_paths 2>/dev/null)"; then
      eval "$paths_output" 2>/dev/null || true
      tasks_file="${TASKS:-}"
      if [ -f "$tasks_file" ]; then
        uc="$(grep -cE '^- \[ \]' "$tasks_file" 2>/dev/null || echo 0)"
        case "$uc" in ''|*[!0-9]*) uc=0 ;; esac
        unchecked_count="$uc"
      fi
    fi
  fi
fi

if [ "${unchecked_count:-0}" -gt 0 ]; then
  reminder=$(cat <<'EOF_REMINDER'
No-skip checkpoint (Spec Kit):

  __TASKS_FILE__
  has __UNCHECKED_COUNT__ unchecked task(s), AND the last message contained a
  defer signal: "__MATCHED_PHRASE__".

"Done" means done right (CLAUDE.md). If a prerequisite is missing (dev server,
deps, docker), set it up — do not skip. Unit tests do not substitute for the
browser smoke test CLAUDE.md requires for UI changes.

To proceed, EITHER:
  1. Actually run the unchecked task(s) and mark them [x] in tasks.md (after they
     are really done), OR
  2. AskUserQuestion for explicit permission to skip / defer, naming the specific
     reason and task ids. Do not write a final summary that includes deferred
     items without that permission.
EOF_REMINDER
)
else
  reminder=$(cat <<'EOF_REMINDER'
No-skip checkpoint:

  The last message contained a defer / skip signal: "__MATCHED_PHRASE__".

"Done" means done right (CLAUDE.md). A skipped step is not done. If a prerequisite
is missing (dev server, deps, docker, a running stack), stand it up and run it — the
agent has Docker, Maven, psql, curl, and a Bash sandbox. "Not practical locally" is
banned (CLAUDE.md / docs/reference/PROCESS.md § Verification Discipline).

To proceed, EITHER:
  1. Actually do the deferred work / run the verification now, then report the real
     evidence, OR
  2. AskUserQuestion for explicit permission to skip / defer, naming the specific
     reason. Do not close the turn with a summary that quietly leaves it undone.
EOF_REMINDER
)
fi

reminder="${reminder//__TASKS_FILE__/$tasks_file}"
reminder="${reminder//__UNCHECKED_COUNT__/$unchecked_count}"
reminder="${reminder//__MATCHED_PHRASE__/$matched_phrase}"

printf '%s' "$reminder" | jq -Rs '{decision: "block", reason: .}'

exit 0
