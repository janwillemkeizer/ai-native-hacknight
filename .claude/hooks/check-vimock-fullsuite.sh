#!/usr/bin/env bash
#
# vi.mock full-suite nudge (PostToolUse on Edit|Write).
#
# A file-level vi.mock(...) in a frontend/referee-portal spec can PASS when run
# scoped (`ng test --include` one file) yet FAIL in the full `ng test` run: the
# @angular/build:unit-test builder gives no per-file module isolation, so another
# spec perturbs the shared mock state (symptom: empty mock.calls ->
# "Cannot read properties of undefined"). See docs/reference/TESTING.md.
#
# Fires only on the change that actually introduces/touches a vi.mock( call
# (Write content or Edit new_string), so editing unrelated lines of a spec that
# already mocks elsewhere stays quiet.
#
# Soft reminder only (additionalContext) — never blocks. Exits 0 on any problem.

set -u

input="$(cat 2>/dev/null || true)"
command -v jq >/dev/null 2>&1 || exit 0

tool="$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)"
case "$tool" in
  Edit|Write) ;;
  *) exit 0 ;;
esac

fp="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
[ -n "$fp" ] || exit 0

# Only frontend / referee-portal spec files (where the Angular vitest builder runs).
case "$fp" in
  */apps/frontend/src/*.spec.ts|*/apps/referee-portal/src/*.spec.ts) ;;
  *) exit 0 ;;
esac

# Did THIS change introduce or touch a vi.mock(...) call?
# Write carries the whole file in .content; Edit carries the inserted text in .new_string.
changed="$(printf '%s' "$input" | jq -r '.tool_input.content // .tool_input.new_string // empty' 2>/dev/null)"
printf '%s' "$changed" | grep -q 'vi\.mock(' || exit 0

base="$(basename "$fp")"
reminder="vi.mock in $base — re-run the FULL \`npx ng test\` (not just \`--include\` on this one file) before trusting it green.

A file-level vi.mock can pass scoped yet fail the full run: the @angular/build:unit-test builder gives no per-file module isolation, so another spec perturbs the shared mock state (symptom: empty mock.calls -> \"Cannot read properties of undefined\"). Prefer testing the logic through a method seam on the service (cast \`service as unknown as { ... }\` and call it directly) over asserting on a module mock's call log. See docs/reference/TESTING.md."

printf '%s' "$reminder" | jq -Rs '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: .}}'
exit 0
