#!/usr/bin/env bash
#
# Reflection actionability gate.
#
# A retro is only worth writing if every item is DISPOSED, not just described.
# This enforces that contract on docs/reflections/ entries:
#
#   - Each bullet under "What went wrong" MUST carry  Prevention:  with a
#     disposition tag — [applied] (fix landed), [follow-up: <tracker>] (tracked),
#     or [accepted: <why no durable fix>] (rare, justified). Prose with no
#     disposition = the "nice diary" failure mode this gate exists to stop.
#
#   - Each bullet under "What went well" MUST carry  Keep:  or  Promote:  — the
#     standing mechanism that makes the good behaviour the default (an existing
#     rule/hook it reinforces, or a new artifact to add). Praise with no
#     mechanism does not change future behaviour.
#
# Mirrors the Fix:/Filed:/Not-a-bug: discipline already enforced for findings.
#
#   edit  (PostToolUse on a reflection file)  -> soft nudge.
#   stop  (Stop)                              -> block on the newest entry.
#
# Exits 0 on any internal problem — never wedge a turn over tooling.

set -u

event="${1:-edit}"
input="$(cat 2>/dev/null || true)"
command -v git >/dev/null 2>&1 || exit 0
command -v jq  >/dev/null 2>&1 || exit 0
command -v awk >/dev/null 2>&1 || exit 0

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null)"
[ -n "${repo_root:-}" ] || exit 0

refl_dir="$repo_root/docs/reflections"

# Pick the file to validate.
target=""
if [ "$event" = "edit" ]; then
  edited="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
  case "$edited" in
    /*) ;;
    *) [ -n "$edited" ] && edited="$repo_root/$edited" ;;
  esac
  case "$edited" in
    "$refl_dir"/*.md) ;;
    *) exit 0 ;;                       # not a reflection edit
  esac
  case "$(basename "$edited")" in
    README.md) exit 0 ;;               # template, not an entry
  esac
  target="$edited"
else
  # Stop: validate the newest dated entry (YYYY-MM-DD-*.md sorts lexicographically).
  target="$(ls "$refl_dir"/20*.md 2>/dev/null | sort | tail -1)"
  [ -n "$target" ] || exit 0
fi
[ -f "$target" ] || exit 0

problems="$(awk '
  function flush(    s) {
    if (bullet == "") return
    s = bullet
    if (section == "wrong") {
      if (s !~ /Prevention:/) {
        print "WRONG_NO_PREVENTION|" headline
      } else if (s !~ /\[applied/ && s !~ /\[follow-up/ && s !~ /\[accepted/) {
        print "WRONG_NO_DISPOSITION|" headline
      } else if (s ~ /[Mm]emory/ && s ~ /\[applied/ && s !~ /hook|check|\.sh|CLAUDE\.md|docs\/|Spec Kit|[Ss]peckit|\.specify|extension point/) {
        # A memory is recall-only — it does not enforce anything. Tagging it
        # [applied] dresses up a non-fix; require a real enforcer (hook, build/CI
        # check, CLAUDE.md/docs rule, or a Spec Kit extension point) or [accepted].
        print "WRONG_MEMORY_NOT_ENFORCED|" headline
      }
    } else if (section == "well") {
      if (s !~ /Keep:/ && s !~ /Promote:/) {
        print "WELL_NO_KEEP|" headline
      }
    }
    bullet = ""; headline = ""
  }
  /^## / {
    flush()
    h = tolower($0)
    if (h ~ /went wrong/)      section = "wrong"
    else if (h ~ /went well/)  section = "well"
    else                        section = "other"
    next
  }
  # New top-level bullet.
  /^- / {
    flush()
    bullet = $0
    headline = $0
    sub(/^- +/, "", headline)
    gsub(/\|/, "/", headline)
    if (length(headline) > 110) headline = substr(headline, 1, 107) "..."
    next
  }
  # Indented continuation of the current bullet.
  /^[ \t]+/ {
    if (bullet != "") bullet = bullet " " $0
    next
  }
  # Blank or other line ends the current bullet.
  { flush() }
  END { flush() }
' "$target")"

[ -n "$problems" ] || exit 0

rel="${target#"$repo_root"/}"
wrong_noprev="$(printf '%s\n' "$problems" | awk -F'|' '$1=="WRONG_NO_PREVENTION"{print "  • " $2}')"
wrong_nodisp="$(printf '%s\n' "$problems" | awk -F'|' '$1=="WRONG_NO_DISPOSITION"{print "  • " $2}')"
well_nokeep="$(printf '%s\n' "$problems" | awk -F'|' '$1=="WELL_NO_KEEP"{print "  • " $2}')"
wrong_memonly="$(printf '%s\n' "$problems" | awk -F'|' '$1=="WRONG_MEMORY_NOT_ENFORCED"{print "  • " $2}')"

reminder="Reflection is not actionable yet — $rel

A retro only changes future behaviour if every item is DISPOSED, not just described."

if [ -n "$wrong_noprev" ]; then
  reminder="$reminder

'What went wrong' item(s) with no Prevention::
$wrong_noprev

Add  Prevention: <mechanism> [applied] | [follow-up: <tracker>] | [accepted: <why none>]  to each.
For [applied], prefer a runtime ENFORCER — a hook in .claude/hooks/, a build/CI check, a CLAUDE.md/docs/reference rule, or a Spec Kit extension point (.specify/) when the finding is about the Spec Kit workflow. A memory is recall-only and does NOT count as [applied] on its own. [accepted] is the justified exception."
fi

if [ -n "$wrong_nodisp" ]; then
  reminder="$reminder

'What went wrong' item(s) with Prevention: but no disposition tag:
$wrong_nodisp

Tag each as [applied], [follow-up: <tracker>], or [accepted: <rationale>] so it is tracked, not lost."
fi

if [ -n "$wrong_memonly" ]; then
  reminder="$reminder

'What went wrong' item(s) whose Prevention is a memory tagged [applied]:
$wrong_memonly

A memory is recall-only — it enforces nothing. Either climb the ladder so it is actually [applied] (a hook in .claude/hooks/, a build/CI check, a CLAUDE.md / docs/reference rule, or a Spec Kit extension point in .specify/ when the finding is about the Spec Kit workflow), or tag it [accepted: recall-only, no automatable check] to be honest that nothing enforces it."
fi

if [ -n "$well_nokeep" ]; then
  reminder="$reminder

'What went well' item(s) with no Keep:/Promote: mechanism:
$well_nokeep

Name the standing mechanism that makes it the default: Keep: <existing rule/hook it reinforces>, or Promote: <new artifact to add>. Praise without a mechanism does not enforce anything."
fi

if [ "$event" = "stop" ]; then
  printf '%s' "$reminder" | jq -Rs '{decision:"block", reason:.}'
else
  printf '%s' "$reminder" | jq -Rs '{hookSpecificOutput:{hookEventName:"PostToolUse", additionalContext:.}}'
fi
exit 0
