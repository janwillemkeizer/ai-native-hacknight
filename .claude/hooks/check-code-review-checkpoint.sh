#!/usr/bin/env bash
#
# Spec Kit code-review checkpoint enforcer.
#
# Scans the current feature's tasks.md via Spec Kit's own feature resolver. For every `## Phase` that contains a
# `[Review]` task, this script checks:
#
#   - all NON-Review impl tasks in that phase are `[x]` or `[X]`, AND
#   - the `[Review]` task itself is still `[ ]`.
#
# That is the "ready for review but review not done yet" condition. When it
# fires:
#
#   * Stop event   -> output {"decision":"block","reason":"..."} so the
#                     harness prevents the turn from ending cleanly.
#   * PostToolUse  -> output {"hookSpecificOutput":{...,"additionalContext":...}}
#                     so the harness injects a system reminder.
#
# Usage:
#   check-code-review-checkpoint.sh stop      < hook-stdin
#   check-code-review-checkpoint.sh edit      < hook-stdin
#
# Exits 0 unconditionally — even on internal failure we want to be invisible
# rather than block Claude over a missing jq or a non-Spec-Kit branch.

set -u

event="${1:-edit}"
input="$(cat 2>/dev/null || true)"

# Tools we depend on: git, jq, awk. If any are missing, exit silently.
command -v git >/dev/null 2>&1 || exit 0
command -v jq  >/dev/null 2>&1 || exit 0
command -v awk >/dev/null 2>&1 || exit 0

# Locate the repo root from the hook's own location (more reliable than $PWD,
# which may be wherever Claude was invoked from).
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null)"
[ -n "${repo_root:-}" ] || exit 0

common_sh="$repo_root/.specify/scripts/bash/common.sh"
[ -f "$common_sh" ] || exit 0

# Reuse Spec Kit's feature resolution so branch prefixes, .specify/feature.json,
# and future upstream path rules stay aligned with the main workflow.
# shellcheck source=/dev/null
source "$common_sh" 2>/dev/null || exit 0

paths_output="$(get_feature_paths 2>/dev/null)" || exit 0
eval "$paths_output"

tasks_file="${TASKS:-}"
[ -f "$tasks_file" ] || exit 0

# For the "edit" event, only fire when tasks.md itself was the file touched —
# otherwise every Edit/Write in the repo would re-scan unnecessarily.
if [ "$event" = "edit" ]; then
  edited="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)"
  edited_abs="$edited"
  case "$edited_abs" in
    /*) ;;
    *) edited_abs="$repo_root/$edited_abs" ;;
  esac
  [ "$edited_abs" = "$tasks_file" ] || exit 0
fi

# Scan tasks.md in a single awk pass for three distinct problems:
#
#   1. PENDING_REVIEW       — every impl task in a phase is [x] but the
#                             phase's [Review] task is still [ ].
#
#   2. OPEN_FINDINGS        — a phase's [Review] task is [x] but its indented
#                             Findings block contains one or more [ ] rows.
#
#   3. UNJUSTIFIED_DEFERRAL — a task is marked [x] (or [/]) but its body
#                             contains "deferred" / "not practical" /
#                             "manual verification" without an indented
#                             Attempted: sub-block giving the actual blocker.
#                             Catches the "I gave up and wrote a paragraph"
#                             failure mode for verification tasks.
#
#   4. UNTREATED_PRE_EXISTING — a task line or finding row references a
#                             pre-existing problem (bug, test failure, PMD
#                             violation, etc.) without an inline resolution
#                             token: Fix: / Filed: / Not-a-bug:.  Catches
#                             the "noted and moved on" failure mode where
#                             a real defect gets flagged-and-walked-away
#                             because it predates the current branch.
#
# Output format (one record per problem, pipe-delimited):
#   PENDING_REVIEW|<phase label>
#   OPEN_FINDINGS|<phase label>|<count>
#   UNJUSTIFIED_DEFERRAL|<task id>|<one-line excerpt>
#   UNTREATED_PRE_EXISTING|<location>|<one-line excerpt>
problems="$(awk '
  # Regex literals (escape the embedded slashes once, in one place).
  #   bug-claim phrasings:        triggers the UNTREATED_PRE_EXISTING check
  #   resolution tokens:          satisfies it
  function looks_like_bug_claim(line,    s) {
    s = tolower(line)
    # "pre-existing" + a noun within ~30 chars
    if (s ~ /pre-existing[^a-z]*([a-z]+ +)?(bug|issue|race|behavi|condition|defect|problem|flaw|vulnerab|fail|violation|warning|smell)/) return 1
    if (s ~ /not a regression/) return 1
    if (s ~ /not introduced by (this change|us)/) return 1
    return 0
  }
  function has_resolution_token(line,    s) {
    s = line
    if (s ~ /Fix: /) return 1
    if (s ~ /Filed: /) return 1
    if (s ~ /Not-a-bug: /) return 1
    return 0
  }
  # A "blocker" the agent can clear with the tooling it already has
  # (Docker/Maven/psql/curl/Bash + the source tree). These are NOT acceptable
  # reasons to demote a verification task to [/] — they ARE the work:
  #   - missing test data    -> create it (insert/seed), exercise, clean up
  #   - service not running   -> stand it up
  #   - cannot find the UI    -> read the template/source for the trigger
  function is_surmountable_blocker(line,    s) {
    s = tolower(line)
    if (s ~ /no (practice|test|mock|seed|sample|fixture|demo)[- ]?(data|game|fixture|record|row)/) return 1
    if (s ~ /(tenant|there|database|db|account|env) (has|have|is|are|had) no /) return 1
    if (s ~ /(is ?n.?t|is not|are ?n.?t|are not|not currently|never|was ?n.?t) running/) return 1
    if (s ~ /requires (standing|spinning|bringing|setting|seeding|creating|importing)/) return 1
    if (s ~ /(need|needs|require|requires|have) to (stand|spin|bring|set|seed|create|import)/) return 1
    if (s ~ /(could ?n.?t|can ?n.?t|cannot|unable to|failed to|did ?n.?t) (find|locate|reach|trigger|surface|exercise)/) return 1
    if (s ~ /not (locatable|reachable|exposed|exercised|surfaced|triggerable)/) return 1
    if (s ~ /no (named )?(button|control|affordance|trigger|element)/) return 1
    if (s ~ /not (practical|feasible)( locally)?/) return 1
    if (s ~ /(smoke|time|verification) budget/) return 1
    return 0
  }
  function flag_pre_existing(location, raw,    excerpt) {
    excerpt = raw
    gsub(/\|/, "/", excerpt)
    sub(/^[ \t]*-?[ \t]*\[[ xX\/]\][ \t]*/, "", excerpt)
    if (length(excerpt) > 120) excerpt = substr(excerpt, 1, 117) "..."
    print "UNTREATED_PRE_EXISTING|" location "|" excerpt
  }
  function flush_findings() {
    in_findings = 0
    last_checked_review_phase = ""
  }
  function flush_deferral(    excerpt) {
    # (1) Deferral language but no Attempted: sub-block — the "gave up and
    #     wrote a paragraph" mode.
    if (current_deferral_task != "" && !current_deferral_has_attempted) {
      excerpt = current_deferral_excerpt
      gsub(/\|/, "/", excerpt)  # avoid breaking pipe-delimited output
      if (length(excerpt) > 120) excerpt = substr(excerpt, 1, 117) "..."
      print "UNJUSTIFIED_DEFERRAL|" current_deferral_task "|" excerpt
    }
    # (2) Task left DEFERRED ([/]) whose stated blocker is one the agent can
    #     clear with its own tooling. Having an Attempted: block does NOT
    #     excuse it — the listed blocker just is not a real wall.
    if (current_track_deferred_task != "" && \
        is_surmountable_blocker(current_track_body)) {
      excerpt = current_track_excerpt
      gsub(/\|/, "/", excerpt)
      if (length(excerpt) > 120) excerpt = substr(excerpt, 1, 117) "..."
      print "SURMOUNTABLE_DEFERRAL|" current_track_deferred_task "|" excerpt
    }
    current_deferral_task = ""
    current_deferral_has_attempted = 0
    current_deferral_excerpt = ""
    current_track_deferred_task = ""
    current_track_excerpt = ""
    current_track_body = ""
  }

  /^## Phase/ {
    current_phase = $0
    flush_findings()
    flush_deferral()
    next
  }

  # Top-level task line (no leading whitespace) closes any open findings/deferral
  # context and (if applicable) opens new tracking for the current task.
  /^- \[[ xX\/]\] T[0-9]+/ {
    flush_findings()
    flush_deferral()
    is_done    = ($0 ~ /^- \[[xX]\]/)
    is_deferred = ($0 ~ /^- \[\/\]/)
    is_review  = ($0 ~ /\[Review\]/)
    if (is_review) {
      if (is_done) {
        review_done[current_phase] = 1
        last_checked_review_phase = current_phase
      } else {
        review_pending[current_phase] = 1
      }
    } else {
      impl_total[current_phase]++
      if (is_done) impl_done[current_phase]++
    }

    # If this task is [x] or [/] AND its body contains deferral language,
    # start tracking for an Attempted: sub-block before the next top-level
    # line.
    if ((is_done || is_deferred) && \
        (tolower($0) ~ /deferred|not practical|manual verification/) && \
        !is_review) {
      # Extract task id (T### token after the checkbox)
      match($0, /T[0-9]+/)
      task_id = (RSTART > 0) ? substr($0, RSTART, RLENGTH) : "T???"
      current_deferral_task = task_id
      current_deferral_excerpt = $0
      sub(/^- \[[ xX\/]\] /, "", current_deferral_excerpt)
      current_deferral_has_attempted = 0
    }

    # Every DEFERRED ([/]) non-review task gets its full body accumulated so we
    # can test the stated blocker against is_surmountable_blocker() on flush.
    # A [/] inherently means "not done" — if the reason is surmountable, the
    # work simply has not been done yet. (Completed [x] tasks are NOT tracked
    # here, so describing a blocker you already overcame will not trip this.)
    if (is_deferred && !is_review) {
      match($0, /T[0-9]+/)
      current_track_deferred_task = (RSTART > 0) ? substr($0, RSTART, RLENGTH) : "T???"
      current_track_excerpt = $0
      sub(/^- \[\/\] /, "", current_track_excerpt)
      current_track_body = $0
    }

    # Pre-existing problem hand-wave detector. If this checked/deferred task
    # references something pre-existing without an inline resolution token,
    # emit the violation immediately.
    if ((is_done || is_deferred) && looks_like_bug_claim($0) && !has_resolution_token($0)) {
      match($0, /T[0-9]+/)
      task_id = (RSTART > 0) ? substr($0, RSTART, RLENGTH) : "T???"
      flag_pre_existing(task_id, $0)
    }
    next
  }

  # Indented "Findings" header immediately follows (modulo blank lines) a
  # checked [Review] line.
  /^[ \t]+Findings/ {
    if (last_checked_review_phase != "") {
      in_findings = 1
      findings_phase = last_checked_review_phase
    }
    next
  }

  # Indented "Attempted:" sub-block satisfies the deferral-tracking gate.
  /^[ \t]+Attempted/ {
    if (current_deferral_task != "") {
      current_deferral_has_attempted = 1
    }
    if (current_track_deferred_task != "") {
      current_track_body = current_track_body " " $0
    }
    next
  }

  # Accumulate any other indented continuation line of a tracked [/] task so
  # the surmountable-blocker test sees the whole reason, not just the headline.
  current_track_deferred_task != "" && /^[ \t]/ {
    current_track_body = current_track_body " " $0
    next
  }

  # Indented finding row inside an active findings block.
  in_findings && /^[ \t]+- \[[ xX\/]\]/ {
    if ($0 ~ /^[ \t]+- \[ \]/) {
      open_findings[findings_phase]++
    }
    # Pre-existing hand-wave check on resolved/deferred finding rows.
    if (($0 ~ /^[ \t]+- \[[xX\/]\]/) && looks_like_bug_claim($0) && !has_resolution_token($0)) {
      label = findings_phase; sub(/^## /, "", label)
      flag_pre_existing(label, $0)
    }
    next
  }

  # Any other non-blank, non-indented line ends both blocks.
  /^[^ \t]/ && !/^$/ {
    flush_findings()
    flush_deferral()
  }

  END {
    flush_deferral()

    for (p in review_pending) {
      if (review_pending[p] && !review_done[p] \
          && impl_total[p] > 0 \
          && impl_done[p] == impl_total[p]) {
        label = p; sub(/^## /, "", label)
        print "PENDING_REVIEW|" label
      }
    }
    for (p in open_findings) {
      if (open_findings[p] > 0) {
        label = p; sub(/^## /, "", label)
        print "OPEN_FINDINGS|" label "|" open_findings[p]
      }
    }
  }
' "$tasks_file")"

if [ -z "$problems" ]; then
  exit 0
fi

# Split the four problem classes for distinct reminder copy.
pending_lines="$(printf '%s\n' "$problems" | awk -F'|' '$1=="PENDING_REVIEW" {print "  • " $2}')"
findings_lines="$(printf '%s\n' "$problems" | awk -F'|' '$1=="OPEN_FINDINGS" {printf "  • %s (%s open finding(s))\n", $2, $3}')"
deferral_lines="$(printf '%s\n' "$problems" | awk -F'|' '$1=="UNJUSTIFIED_DEFERRAL" {printf "  • %s — %s\n", $2, $3}')"
surmountable_lines="$(printf '%s\n' "$problems" | awk -F'|' '$1=="SURMOUNTABLE_DEFERRAL" {printf "  • %s — %s\n", $2, $3}')"
preexisting_lines="$(printf '%s\n' "$problems" | awk -F'|' '$1=="UNTREATED_PRE_EXISTING" {printf "  • %s — %s\n", $2, $3}')"

reminder="Spec Kit code-review checkpoint pending in:
  $tasks_file
"

if [ -n "$pending_lines" ]; then
  reminder="$reminder
Phase(s) ready for review but [Review] task still unchecked:
$pending_lines

The implementation tasks are complete. Before continuing to the next phase (or stopping the turn), invoke whatever code-review mechanism is currently available — try in this order:

  1. Skill('superpowers:requesting-code-review')
  2. Agent(subagent_type='code-reviewer', ...) if such an agent is installed
  3. A targeted general-purpose Agent prompted explicitly to perform a code review against plan.md, data-model.md, and the Constitution

After the review is performed, paste the reviewer's findings block under the [Review] task using the project's Findings convention (see .specify/presets/app-workflow/templates/tasks-template.md § '[Review] Findings Convention'). Mark the [Review] task as [x] only when every finding row is [x] or [/]."
fi

if [ -n "$findings_lines" ]; then
  reminder="$reminder
Phase(s) with a checked [Review] but open [ ] rows in the Findings block:
$findings_lines

Every finding row MUST be either [x] (resolved) or [/] (deferred with rationale on the same line). An open [ ] row means a reviewer-surfaced issue was never addressed — exactly the failure mode this gate exists to prevent."
fi

if [ -n "$deferral_lines" ]; then
  reminder="$reminder
Task(s) marked complete with deferral language but no Attempted: sub-block:
$deferral_lines

A verification task is not 'deferred' just because doing it requires standing up infrastructure. The agent has Docker, Maven, psql, curl, and a project Bash sandbox — use them. See docs/reference/PROCESS.md § Verification Discipline. Either:
  (a) actually run the verification and replace the deferral note with an evidence pointer (commit a log/screenshot under docs/features/<spec>/verification/), OR
  (b) demote to [/] and add an Attempted: sub-block listing what you tried and the concrete blocker."
fi

if [ -n "$surmountable_lines" ]; then
  reminder="$reminder
Task(s) left DEFERRED ([/]) whose stated blocker is one you can clear yourself:
$surmountable_lines

These are NOT real blockers — they are the work. An Attempted: block does not excuse them. Clear the blocker and finish the task ([x]):
  • \"no test/practice data\" / \"tenant has no X\"  -> CREATE the data (insert/seed via psql or the API), exercise the flow, then delete it. Mock-data-and-clean-up is expected, not a reason to stop.
  • \"server/backend/Docker not running\"            -> stand it up (docker compose up -d, ./mvnw spring-boot:run, ng serve). You have the sandbox.
  • \"couldn't find / locate the trigger\", \"no named button\", \"not exposed\"  -> READ the component template/source to find what emits the event (e.g. a row click, a menu item), then drive it. Not finding it in one snapshot is not a wall.
  • \"smoke/time budget\", \"not practical locally\"  -> banned phrasings (see docs/reference/PROCESS.md § Verification Discipline).

Only keep [/] when the blocker is genuinely outside your reach (e.g. a third-party prod credential you do not have) — and then say exactly that, not a surmountable proxy."
fi

if [ -n "$preexisting_lines" ]; then
  reminder="$reminder
Task(s)/finding row(s) referencing a pre-existing problem without a resolution token:
$preexisting_lines

\"Pre-existing\" / \"not a regression\" / \"not introduced by this change\" are NOT valid dispositions. The user is shipping to production; they do not care which commit introduced a defect, only that it exists. See docs/reference/PROCESS.md § Nothing Pre-Existing Is Accepted. Add one of these inline resolution tokens on the same line:

  Fix: <reference>         actually fixed in this branch (default for any real bug)
  Filed: <tracker>         tracked follow-up (issue, ticket, TODO with link)
  Not-a-bug: <rationale>   explicit determination of false positive / intentional design

Bugs that affect production data integrity, security, correctness, or UX are ALWAYS 'Fix:', never 'Filed:'."
fi

if [ "$event" = "stop" ]; then
  # Block the stop so Claude has to address the pending review or open findings.
  printf '%s' "$reminder" | jq -Rs '{decision: "block", reason: .}'
else
  # Soft nudge: inject as additional context after the Edit/Write.
  printf '%s' "$reminder" | jq -Rs '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: .}}'
fi

exit 0
