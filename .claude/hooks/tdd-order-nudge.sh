#!/usr/bin/env bash
#
# TDD-order nudge (PostToolUse on Write).
#
# Reinforces RED-first: a NEW implementation file written before its spec exists
# means the failing test wasn't written first. This is the cheap, reliable proxy
# the games-component retro asked for — it can't run the suite, but "impl file
# created with no co-located *.spec.ts yet" is exactly the spec-after smell.
#
# Spec-first satisfies it for free: if you Write foo.spec.ts before foo.ts, the
# spec already exists when foo.ts lands -> no nudge. Write foo.ts first -> nudge.
#
# Soft reminder only (additionalContext) — never blocks. Exits 0 on any problem.

set -u

input="$(cat 2>/dev/null || true)"
command -v jq  >/dev/null 2>&1 || exit 0
command -v git >/dev/null 2>&1 || exit 0

# Only fresh files are written with Write; Edit mutates existing ones.
tool="$(printf '%s' "$input" | jq -r '.tool_name // empty' 2>/dev/null)"
[ "$tool" = "Write" ] || exit 0

fp="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
[ -n "$fp" ] || exit 0

# Only the Angular app source trees, where this repo's TDD convention applies.
case "$fp" in
  */apps/frontend/src/app/*.ts|*/apps/referee-portal/src/app/*.ts) ;;
  *) exit 0 ;;
esac

base="$(basename "$fp")"
# File kinds that carry no unit-testable behaviour (or are themselves tests).
case "$base" in
  *.spec.ts|*.module.ts|*.routes.ts|*.config.ts|*.model.ts|*.models.ts|*.d.ts\
  |index.ts|main.ts|main.server.ts) exit 0 ;;
esac

dir="$(dirname "$fp")"
stem="${base%.ts}"
[ -f "$dir/$stem.spec.ts" ] && exit 0   # spec already present -> RED-first met

repo_root="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || exit 0
# Already tracked => an existing file being rewritten, not a fresh impl. Skip.
if git -C "$repo_root" ls-files --error-unmatch "$fp" >/dev/null 2>&1; then
  exit 0
fi

rel="${fp#"$repo_root"/}"
reminder="TDD order — $rel was created with no co-located ${stem}.spec.ts.

superpowers:test-driven-development wants the FAILING test FIRST (RED): write
${stem}.spec.ts, watch it fail, then make it pass. Writing the spec first also
silences this nudge. If this file is pure types/constants/wiring with nothing to
assert, ignore it."

printf '%s' "$reminder" | jq -Rs '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: .}}'
exit 0
