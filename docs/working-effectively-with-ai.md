# Working effectively & efficiently with AI

## The Feature Development Edition 

### How I tame Claude Code with Spec Kit

*A tour of the pitfalls — and how I closed each one in this project.*

---

## You've felt this

**Vibe coding**: prompting your way forward, ad hoc — nothing written down.

It feels fast. Then it doesn't:

- You explain the convention. Again.
- You re-fix the same mistake. Again.
- You re-state the same constraint. Again.

Every new session, the AI has forgotten everything you taught it last time. You're not building — you're **re-briefing, forever.**

Fine for a throwaway prototype. Murder on a codebase you have to live in.

> Why does this keep happening? Because you're working with a very particular kind of developer.

---

## An LLM is a developer with amnesia

> ## Brilliant. Knows every framework. Forgets everything the moment it walks out the door.

It has never seen your codebase. It doesn't remember your conventions, yesterday's decisions, or that you're on Spring Boot 4 — and it won't, on its own. **You** have to hand it the memory.

So stop asking *"how do I get a smarter developer?"*

Ask: **"how would I make an amnesiac genius productive on my team?"**

> You'd write the rules down. You'd point them at the real code before they touch it. You'd put a sticky note on the monitor. That's the whole talk.

---

## ...and it doesn't read minds

The amnesia is only half the problem. The other half:

> ## Exceptional at pattern completion. Hopeless at mind reading.

When context is missing, the amnesiac **doesn't stop and ask.** It makes an assumption and keeps typing — confidently, and sometimes wrong.

So however capable the agent is, it **still needs unambiguous instructions.** Every gap you leave is a gap it will fill with a guess.

> "Be explicit" isn't bureaucracy. It's the only alternative to letting it improvise.

---

## The one message

> ## Effectiveness = context engineering

The amnesiac's **default behavior is its worst behavior** — it's just *"what it does when the right information isn't in front of it."*

Working effectively means engineering that context **deliberately**: load the right knowledge, at the right moment, and keep the wrong stuff out.

> Everything that follows — Spec Kit, the constitution, the hooks — is one idea: **brief the amnesiac, every time, at the right time.**

---

## Context has a *time* dimension

"Context engineering" sounds grand. For the amnesiac developer, it's three concrete habits:

| Pillar | The amnesiac analogy | In this repo |
|---|---|---|
| **Persistent** | The onboarding doc you hand them every morning | constitution + `CLAUDE.md` |
| **Just-in-time** | "Go read the actual code before you change it" | Explore subagent, `context7`, local source |
| **Decision-time** | The sticky note on the monitor: *"ran the tests?"* | the **hooks** — fire the instant they try to cut a corner |

> The 7 pitfalls ahead are not 7 separate tips. They are 7 ways an amnesiac forgets — and one fix each.

---

## What is Spec Kit?

**Spec-Driven Development (SDD): making your technical decisions explicit, reviewable, and evolvable** — instead of buried in a throwaway prompt.

Don't let the AI jump straight to code — force it through a fixed chain of artifacts first.

> Demystified: **Spec Kit is just a handful of shell scripts and markdown files.** That's it.

| Command | Produces |
|---|---|
| `/speckit.constitution` | The **constitution** — fixed principles that bind every feature |
| `/speckit.specify` | `spec.md` — what & why (no tech yet) |
| `/speckit.clarify` | Targeted questions on vague requirements |
| `/speckit.plan` | `plan.md` + `research.md` + `data-model.md` + `contracts/` |
| `/speckit.tasks` | `tasks.md` — ordered, checkable task list |
| `/speckit.analyze` | Cross-artifact consistency check |
| `/speckit.implement` | Only now: code |

```mermaid
flowchart LR
    C[constitution] --> S["specify<br/>spec.md"] --> CL[clarify] --> P["plan<br/>plan.md + research.md"] --> T["tasks<br/>tasks.md"] --> A[analyze] --> I["implement<br/>code"]
```

> Core idea: **thinking before typing becomes a required step, not a good intention.**

---

## What's off-the-shelf, what's me

Be clear about the layers — three different things, often lumped together:

| Layer | What | Where it comes from |
|---|---|---|
| **Claude Code** | the agent, hooks, `CLAUDE.md`, Explore, skills | the tool, out of the box |
| **Spec Kit** | `/speckit.*` commands, the spec→plan→tasks artifacts | an add-on you install |
| **My customizations** | the 17 principles, `policy.yml`, the *content* of the hooks | **I wrote these** |

**How you customize — without forking core files:**

- **Presets** *override* the built-in templates & commands (spec, plan, tasks, constitution).
- **Extensions** *add new* commands, templates, and phases.
- Spec Kit resolves a template through a stack — here: `presets → extensions → core`. Upstream stays pristine in `vendor/spec-kit/`, my layer sits on top — so I can still upgrade.

> Spec Kit gives you the skeleton. The principles and gates that make it bite — that's the work. Don't expect to `install` your way to this.
>
> **The product is a workflow where the AI has to obey my project's rules.**

---

## My layer, concretely

**Preset `app-workflow`** — bends the *existing* workflow:

| Item | Type | Strategy |
|---|---|---|
| `speckit.{specify, plan, tasks, implement}` | command | **append** my addenda to upstream |
| `plan-template`, `tasks-template` | template | **replace** — but rebuilt from upstream + my addendum |

📎 [`preset.yml`](../.specify/presets/app-workflow/preset.yml) · commands: [`speckit.specify.md`](../.specify/presets/app-workflow/commands/speckit.specify.md) · [`speckit.plan.md`](../.specify/presets/app-workflow/commands/speckit.plan.md) · [`speckit.tasks.md`](../.specify/presets/app-workflow/commands/speckit.tasks.md) · [`speckit.implement.md`](../.specify/presets/app-workflow/commands/speckit.implement.md) · templates: [`plan-template.md`](../.specify/presets/app-workflow/templates/plan-template.md) (+ [addendum](../.specify/presets/app-workflow/templates/plan-template.addendum.md)) · [`tasks-template.md`](../.specify/presets/app-workflow/templates/tasks-template.md) (+ [addendum](../.specify/presets/app-workflow/templates/tasks-template.addendum.md))

**Extension `app-policy`** — adds *new* capability:

| Item | Type | When it runs |
|---|---|---|
| `speckit.app-policy.{validate, update}` | new command | on demand |
| `before_plan` · `after_tasks` · `after_implement` | hook | auto-validates policy at each boundary |

📎 [`extension.yml`](../.specify/extensions/app-policy/extension.yml) (declares the commands + the three hooks) · [`speckit.policy.validate.md`](../.specify/extensions/app-policy/commands/speckit.policy.validate.md) (the `speckit.app-policy.validate` command) · [`speckit.project.update.md`](../.specify/extensions/app-policy/commands/speckit.project.update.md) (the `speckit.app-policy.update` command)

> Commands I *append* to; templates I *replace* — but the replacement is **generated** from upstream + my addendum. That's why upgrades stay controllable.

---

## The spec is yours. The framework briefs the agent.

The spec covers *your feature*. But the agent needs far more than that to act well — and the framework supplies it, without you re-typing it each time.

| The spec (`spec.md`) | The framework (constitution, templates, research library) |
|---|---|
| What *this* feature must do | What's true for *every* feature |
| Changes per feature | Standing context, always loaded |
| Just-in-time context | Persistent context |

> You write the spec. Spec Kit gives the amnesiac everything else it should have remembered.

---

## Three ways to enforce

Enforcement isn't binary. There's a ladder, weakest to strongest:

| Tier | What | Strength | Examples |
|---|---|---|---|
| 🗣️ **Soft** | rules the agent *reads* and usually follows | the briefing — degrades as context fills | constitution, `CLAUDE.md`, `policy.yml` |
| 📋 **Checkable** | a script that *proves* compliance: exit 0/1 | drift becomes visible, but runs when invoked | `validate.sh`, `mvnw verify`, `ng build` |
| 🧱 **Hard runtime** | a hook the agent *can't* step past | unskippable — `{"decision":"block"}` on `Stop` | `.claude/hooks/` |

```
.claude/hooks/check-code-review-checkpoint.sh   → blocks "Stop" on open reviews/findings
.claude/hooks/check-no-skipped-tasks.sh         → blocks silently skipped tasks
```

> The move: **push every rule as far down the ladder as it'll go.** Anything a script can check shouldn't stay a soft rule — because soft rules **erode** as the context window fills, and the hard ones are what hold when they do.

The rest of this talk: **7 pitfalls → 7 concrete countermeasures.**

---

## Pitfall 1 — Bias toward progress

> *"Skip tests, skip reviews — just keep going."*

**Fix: discipline you can't route around.**

- Every phase in `tasks.md` ends with a required `[Review]` task.
- A **hook blocks the agent from stopping** while a review or finding is still open.
- Principle X (Test Quality): 100% tests green — no `@Ignore`, no "fix later".

> The review stops being a suggestion. The agent can't get past the hook without it.

📎 [`.claude/hooks/check-code-review-checkpoint.sh`](../.claude/hooks/check-code-review-checkpoint.sh)

---

## Pitfall 2 — Verbose code

> *"Ten lines where three would do."*

**Fix: "less code" as an explicit, enforced rule.**

- Principle I (Simplicity First) — *Minimal Code*: **"Every line of code is a liability."** No code "just in case".
- **CSS budgets** in `angular.json` fail the build past 8 / 12 kB per component.
- The rule is **"split, don't loosen"** — split the component, never raise the budget.

📎 [`apps/frontend/angular.json`](../apps/frontend/angular.json) · [`.specify/memory/constitution.md`](../.specify/memory/constitution.md) (Principle I — Simplicity First) · [`CLAUDE.md`](../CLAUDE.md) (KISS)

---

## Pitfall 3 — Reinventing the wheel

> *"A custom cache / drag-drop, while the framework already ships one."*

**Fix: Framework-First as a mandatory research step.**

- Principle XI (Framework-First Development) — research the framework first; custom code must be **justified in `plan.md`**.
- `@Cacheable`, `withAutoRefreshToken`, CDK drag-drop — over DIY.
- Policy: an **`Explore` subagent** is required for both `specify` and `plan` — map the domain before designing.

> "Don't invent what already exists" becomes a gate, not a hope.

📎 [`.specify/project/policy.yml`](../.specify/project/policy.yml) (`explore_required_for`) · [`.specify/memory/constitution.md`](../.specify/memory/constitution.md) (Principle XI — Framework-First Development; Principle XVII — Explore Tool Discipline)

---

## Pitfall 4 — Stale training data, old syntax

> *"Writes Spring Boot 3 patterns while we're on 4.0.6."*

**Fix: current sources, not memory.**

- *Modern Syntax Requirements*: a hard per-language list of what's allowed.
- **Pull live docs via `context7` / `Ref` MCP** — even for "well-known" frameworks.
- **The `/speckit.plan` phase must check the research library *before* any new research** — a literal checkbox in the plan template. Findings are persisted with version + date, then re-read next time.

> The loop: the amnesiac writes down what it learns — and the next plan **forces it to re-read that** before it trusts its own memory.

📎 [`.specify/presets/app-workflow/commands/speckit.plan.md`](../.specify/presets/app-workflow/commands/speckit.plan.md) · [`.specify/memory/research-library.md`](../.specify/memory/research-library.md) · [`.specify/memory/constitution.md`](../.specify/memory/constitution.md) (Principle XIII — Research Library Discipline; Modern Syntax Requirements)

---

## Pitfall 5 — Barry's tip: read the actual source

> *"Docs sometimes lie; the implementation doesn't."*

**Fix: read the real source — mandatory for Keycloak & TimeFold.**

- Cloned repos live in the project: `keycloak/`, `timefold-solver/`.
- **Check out the matching version tag first** — read what you actually run.
- Reading the source is required even when the docs answer.

> Edge cases and defaults no doc page mentions, you get straight from the source.

📎 [`.specify/memory/constitution.md`](../.specify/memory/constitution.md) (Principle IX — Framework Research Best Practices › Local Source Code Inspection) · cloned repos `keycloak/`, `timefold-solver/`

---

## Pitfall 6 — Code that's below standard

> ## "You always get code out of AI. The question is: what *kind*?"

It compiles, it runs — and it's sloppy, off-style, off-convention.

**Fix: let the linters be the standard, with zero tolerance — then a mandatory review on top.**

- ESLint + PMD (`./mvnw verify`): **build fails on any violation** — quality isn't a matter of taste.
- *Nothing Pre-Existing Is Accepted* — a problem is yours the moment you see it, even if you didn't write it.
- Only three exits: **`Fix:` / `Filed:` / `Not-a-bug:`** — "not my regression" is **banned**, and the hook scans for it.
- **Mandatory code review, enforced by a hook** — linters catch *style*; they can't catch a missing DTO or a wrong assumption. So every phase in `tasks.md` ends with a required `[Review]` task, and the hook **blocks `Stop`** until the review has run *and* every surfaced finding is resolved (`[x]`) or deferred with rationale (`[/]`). The review stops being optional — the agent can't end its turn around it.

📎 [`quality/pmd-ruleset.xml`](../quality/pmd-ruleset.xml) · [`apps/frontend/eslint.config.js`](../apps/frontend/eslint.config.js) · [`.claude/hooks/check-code-review-checkpoint.sh`](../.claude/hooks/check-code-review-checkpoint.sh) (the lint-disposition scan *and* the `[Review]`-checkpoint block) · [`CLAUDE.md`](../CLAUDE.md) (Mandatory Code Reviews)

---

## Pitfall 7 — Comment spam

> *"`// increment counter` above `counter++`."*

A tell of LLM-written code: it narrates every line.

**Fix:** comments explain the *why*, never the *what* — the rest is the commit message's job.

📎 [`.specify/memory/constitution.md`](../.specify/memory/constitution.md) (Principle I — Simplicity First › Comment Discipline)

---

## The pattern behind it all

Every pitfall is the same failure: **the right context wasn't in front of the model.** Every fix puts it there — at one of the three moments.

| Pitfall | Missing context | Delivered as |
|---|---|---|
| Skips tests/reviews | "not done yet" | **Decision-time** — hook blocks `Stop` |
| Verbose code · too many comments | the standard | **Persistent** — constitution + `CLAUDE.md` |
| Reinvents the wheel | what already exists | **Just-in-time** — Explore + Framework-First |
| Stale syntax · docs ≠ truth | current reality | **Just-in-time** — context7 + local source |
| Leaves lint/PMD | "it's yours now" | **Decision-time** — hook scans banned phrasings |

> **Don't rely on the model's good intentions — engineer its context.**
> Spec Kit forces context to *accumulate before code*: spec → research → plan → tasks is "build up context, gate by gate."

---

## Every gate is a scar

> ## "Every gate in my setup is a scar from something that went wrong before."

These rules aren't bureaucracy I imagined — each one is a bug that shipped once.

- **Features 136 & 137:** the plan said *"update callers"* — the agent missed `SwapTimeoutProcessor`, then missed more call sites in the next feature. *Then* I added the **Call-Site Impact Analysis** gate to the plan template.
- **Feature 149:** the agent marked the work **done**. The mandatory `[Review]` gate caught a **Critical** miss:

> `KnkvTenantSyncQueue.drainOne` — an uncaught exception left `draining = true` **forever**. The queue would stall permanently, and silently.

A second gate — *live* verification — then caught a data-integrity column-clobber (fixed with `@DynamicUpdate`).

> Without the gates, **all of these ship green.** That's the whole argument.

📎 [`149…/tasks.md`](../docs/features/149-throttle-knkv-backup-check/tasks.md) (the review save) · [`plan-template.addendum.md`](../.specify/presets/app-workflow/templates/plan-template.addendum.md) (the Call-Site gate)

---

## "Isn't this a lot of overhead?"

Yes. It costs more **time** and more **tokens** — Explore runs, multi-artifact specs, review passes, re-runs whenever a gate goes red.

And in return:

> ## It produces code I can *actually use.*

Not a confident draft I have to babysit, re-review, and re-fix. Vibe coding is faster to **type**. This is faster to **ship something you trust.**

> And the overhead buys down the real risk: **it's not that the agent is too slow — it's that it forgets something you only notice in production.**

---

## So, the takeaway

> ## You can't cure the amnesia. You can brief the developer.

1. **Persistent** — write down what's always true (constitution, `CLAUDE.md`). The onboarding doc, every morning.
2. **Just-in-time** — pull the truth before you act (Explore the domain, fetch live docs, read the real source).
3. **Decision-time** — put the reminder where the temptation is (hooks that block the corner-cut).

The model doesn't get smarter. **Your context engineering does.**

---

## Sources in this repo

- `CLAUDE.md` — process discipline, banned phrasings, zero tolerance
- `.specify/memory/constitution.md` — the 17 principles, esp. **I** Simplicity First · **IX** Framework Research Best Practices · **X** Test Quality · **XI** Framework-First Development · **XII** Code Quality Discipline · **XIII** Research Library Discipline · **XV** Backend Verification Discipline · **XVII** Explore Tool Discipline
- `.claude/hooks/check-code-review-checkpoint.sh` — review/findings gate
- `.claude/hooks/check-no-skipped-tasks.sh` — anti-skip gate
- `.specify/memory/research-library.md` — version-stamped research findings
- `apps/frontend/angular.json` — CSS budgets

**Questions?**
