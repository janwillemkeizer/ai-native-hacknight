#!/usr/bin/env bash
#
# Verification-claim enforcer.
#
# Stop-hook only. Reads the last assistant message from the conversation transcript
# and blocks the turn when it does BOTH of:
#   1. claims the work is done / fixed / verified / ready, AND
#   2. admits a verification step was NOT run (smoke test, e2e, the stack wasn't
#      stood up, "not run locally", "would need X running", ...).
#
# That conjunction is the dangerous shape: a confident "all done" that quietly rests
# on an un-run check. It is narrower and higher-precision than
# check-no-skipped-tasks.sh (which fires on defer/skip vocabulary alone). The two
# overlap by design — defense in depth — and the override for both is the same: run
# it, or AskUserQuestion to skip.
#
# Written 2026-06-15 after a refactor turn closed with "BUILD SUCCESS … I did not run
# the manual end-to-end / frontend smoke steps" — a completion claim riding on an
# un-run verification — and no hook caught it.
#
# Usage:
#   check-verification-claims.sh stop      < hook-stdin
#
# Exits 0 on any internal trouble — invisible rather than blocking over missing jq or
# transcript-parse trouble.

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

# Already a Stop-hook reentry? Don't block twice.
stop_active="$(printf '%s' "$input" | jq -r '.stop_hook_active // false' 2>/dev/null || true)"
[ "$stop_active" = "true" ] && exit 0

transcript_path="$(printf '%s' "$input" | jq -r '.transcript_path // empty' 2>/dev/null || true)"
last_assistant="$(hook_last_assistant_text "$transcript_path")"
[ -n "${last_assistant:-}" ] || exit 0

# --- Completion claim --------------------------------------------------------------
claim_pattern='(all (the )?(tests?|checks?|suites?) (pass|passed|are green|are passing)|build success|implementation (is )?complete|all done|now (complete|done)|done( and|,|\.| —| ✅)|fully (working|verified|tested|done)|ready to (merge|ship|commit|deploy|review)|good to go|works (correctly|as expected|end-to-end)|verified (live|end-to-end)|✅)'

# --- Un-run verification admission -------------------------------------------------
# HOOK_UNRUN_VERIFY is shared with check-no-skipped-tasks.sh via lib/last-assistant.sh
# so the two hooks agree on what "an un-run check" looks like.
# Block ONLY when both a claim AND an un-run admission are present.
printf '%s' "$last_assistant" | grep -iqE "$claim_pattern" || exit 0
printf '%s' "$last_assistant" | grep -iqE "$HOOK_UNRUN_VERIFY" || exit 0

claim_hit="$(printf '%s' "$last_assistant" | grep -ioE "$claim_pattern" | head -n 1)"
unrun_hit="$(printf '%s' "$last_assistant" | grep -ioE "$HOOK_UNRUN_VERIFY" | head -n 1)"

reminder=$(cat <<'EOF_REMINDER'
Verification-claim checkpoint:

  The last message claims completion ("__CLAIM_HIT__") while also admitting an
  un-run verification step ("__UNRUN_HIT__").

A completion claim that rests on a check you did not run is not "done" — it is a
guess with a green coat of paint. CLAUDE.md: the agent IS the runtime; "not
practical locally" is banned. You have Docker, Maven, psql, curl, and a Bash
sandbox; the dev stack can be stood up.

To proceed, EITHER:
  1. Actually run the verification now (stand up whatever it needs), then report the
     real observed result, OR
  2. AskUserQuestion for explicit permission to ship without it, naming the specific
     step and why. Do not close the turn asserting success on top of an un-run check.
EOF_REMINDER
)
reminder="${reminder//__CLAIM_HIT__/$claim_hit}"
reminder="${reminder//__UNRUN_HIT__/$unrun_hit}"

printf '%s' "$reminder" | jq -Rs '{decision: "block", reason: .}'

exit 0
