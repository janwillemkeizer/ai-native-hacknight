#!/usr/bin/env bash
#
# CI-config validation gate (PostToolUse on Edit|Write to .gitlab-ci.yml).
#
# A malformed pipeline breaks EVERY push, and a local YAML parse can't catch
# GitLab job/keyword errors — only `glab ci lint` (authoritative, against the
# real schema) can. So this enforces the validation that was previously only a
# memory ("validate CI with glab"): a genuinely INVALID config blocks; a glab or
# network error degrades to a soft nudge so infra hiccups never false-block.
#
# Exits 0 on any internal problem — the gate must never wedge a turn over tooling.

set -u

input="$(cat 2>/dev/null || true)"
command -v jq  >/dev/null 2>&1 || exit 0

fp="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
case "$fp" in
  */.gitlab-ci.yml|.gitlab-ci.yml) ;;
  *) exit 0 ;;
esac

command -v glab >/dev/null 2>&1 || exit 0   # glab absent (headless/CI) -> skip
command -v git  >/dev/null 2>&1 || exit 0
repo_root="$(git -C "$(dirname "$fp")" rev-parse --show-toplevel 2>/dev/null)" || exit 0

out="$(cd "$repo_root" && glab ci lint "$fp" 2>&1)"

# Valid -> nothing to say.
case "$out" in
  *"is valid"*) exit 0 ;;
esac

# Authoritatively invalid -> block with the validation errors.
if printf '%s' "$out" | grep -qi "is invalid"; then
  reminder="glab ci lint reports .gitlab-ci.yml is INVALID — fix before pushing; a malformed pipeline breaks every push:

$out"
  printf '%s' "$reminder" | jq -Rs '{decision: "block", reason: .}'
  exit 0
fi

# Ambiguous (glab not authed, offline, etc.) -> nudge, never a false block.
reminder="Could not auto-validate .gitlab-ci.yml (glab error below). Run \`glab ci lint\` manually before relying on the pipeline:

$out"
printf '%s' "$reminder" | jq -Rs '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: .}}'
exit 0
