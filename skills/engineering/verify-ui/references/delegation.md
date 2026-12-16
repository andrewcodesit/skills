# Delegation Standard

Load before launching any subagent. When the global `AGENTS.md` carries a short Delegation core,
this file holds the detail. The harness-neutral rules come first; each harness's binding of roles to
named agents and models follows at the end.

## When to delegate

Delegation trades tokens for context. A subagent starts cold and re-reads what the main thread
already holds, so it costs *more* total tokens; what it buys is a main thread that stays short and an
expensive read that never lands in it. Delegate when that trade is favourable, not by reflex.

- **Threshold.** Work that touches under ~10 files and one concern, with linear dependencies, runs
  in a single agent. Splitting implementation across agents pays only above ~20 files across two or
  more concerns that partition cleanly.
- **Large or unpredictable input, small output.** Delegate multi-file audits and reviews, broad
  codebase searches, long iterative fix loops, a validation run whose output may be silence or forty
  errors, browser sessions, and any exploration the main thread will never need again. A skill that
  writes its report to `~/.agents/` and prints only a path is the ideal candidate.
- **Whole-plan handoff.** An approved plan that touches ~5 or more files, or has 3 or more tasks,
  goes to Plan executor runs instead of the main thread. The plan file is the briefing, so a run
  costs one cold boot, and the main thread keeps only the status reports and then reviews each diff.
  Split the plan into runs by **risk class** (see Capability by risk): a stretch of phases whose
  tasks are all standard-class runs on the standard model; only a stretch that contains a
  hard-class task runs on the contract model. A plan with no hard-class task runs entirely on the
  standard model. Each run covers a few phases and stops before its context reaches ~150k; the next
  run starts fresh from the ticked boxes in the plan file. In harnesses where the main thread handles contract work
  inline, it handles the hard-class stretches it planned itself. Plans below the threshold run
  inline. For Claude Code, use the binding below to decide which work is ready for handoff and
  which model executes it.
- **Design-led work** - a new or reshaped screen or flow, a UX or visual review, or a UI task where
  the quality of the experience is the point - is split in three. The Designer writes the design
  spec (flow, layout per breakpoint, every state, tokens, components, copy) to a file; the
  Implementer builds it from that spec on `standard` Risk; the Designer then reviews the built
  result against the spec, and its findings go back to the Implementer. The Designer never writes
  the production code. In a whole-plan handoff, the spec comes first and its implementation joins
  the Plan executor's work.
- **Keep inline:** small and medium edits (copy, i18n keys, a component, route wiring, a helper, a
  review's fix list), a single command whose output you need anyway (pipe it through
  `| tail -n 40`), and anything needing conversation context a briefing cannot carry.
- **Several tracker tasks** run as one `/start-task` per task (or a batch, below), never as a generic
  agent per task. Independent tasks the user wants run in parallel follow `start-task`'s Parallel
  tasks flow: one git worktree per task, an `architect` plans each, the user approves each plan,
  then a `foreman` executes each approved plan in its worktree.

## The cap

- **At most 3 subagents per task run**, counting every kind and every re-spawn. Continuing an agent
  that already ran does not count.
- **Exempt: Searcher and Validator.** They run on the cheapest model, read only, and return a short
  answer, so they do not count against the cap; at most 3 of each per task run. Every other role,
  the Browser verifier and Designer included, counts.
- **Executor runs of one plan count as one.** Splitting an approved plan into runs by risk class
  (and restarting a run from the plan's ticked boxes) does not add to the count: every `foreman` or
  `smith` run on that plan is one subagent against the cap.
- More requires asking the user first, with the count and the reason. A skill invocation, a plan
  approval, or "go" is never that approval.
- **Batches.** A batch approval that names N tasks authorises N task runs, each under its own cap of
  3. The approval message must state N; it never raises the per-run cap. In the parallel flow, a
  task's `architect` and `foreman` count against that task's own cap.
- **Top-level sessions are not subagents.** A separate top-level session per task (headless run or
  workflow step) is a task run, not a subagent, so it may delegate within its own cap. A subagent
  never spawns subagents unless the user asked for orchestration; when a skill that delegates runs
  inside a subagent, it runs every step inline.
- **Parallel is a speed lever, not a savings lever.** Concurrent agents finish sooner for about the
  same total tokens. Fan out only within the cap, and never give two agents overlapping files.

**Standing authorization.** Invoking a skill whose steps call for delegation authorizes delegation
within the cap for the work that skill defines - never beyond the cap, and never for unrelated work.
State the assignment before launching so the user can veto it.

## Roles, not generic agents

Skills describe delegated work by role. Use the harness's named agent for the role (see the binding
below); a generic agent is the last resort. When the named agent is not installed in this
environment, use the harness's generic subagent with the same briefing and output contract.

| Role | Used for |
| --- | --- |
| Searcher | a broad "where is X" sweep |
| Planner | one scoped technical decision or one implementation plan per delegated task (`plan` steps 2, 4, 5) |
| Implementer | one plan task from a briefing pack (`execute`) |
| Plan executor | one whole approved plan, end to end, in a worktree (parallel tasks) or the task checkout (whole-plan handoff) |
| Reviewer | read-heavy audits and reviews (`code-review`, `verify-ts`, `tests-audit`, `cleanup`) |
| Refuter | trying to disprove one finding before it is acted on |
| Validator | typecheck, lint and tests after a change |
| Browser verifier | `verify-ui` and project browser checks |
| Designer | design specs for new or reshaped screens and flows, UX and visual reviews; never implements |

Project-specific agents (domain auditors, a project validator) are routed by the project's own
`AGENTS.md`.

**Never wrap a skill in an agent.** A subagent whose whole instruction is "invoke skill X" pays a full
cold boot to reach a call the main thread could make directly, and pushes the skill's own delegation
one level deeper than the no-nesting rule allows. Invoke the skill inline and let it decide what to
delegate. If a wrapper agent is proposed, say so and invoke the skill instead.
`architect` and `foreman` are not wrappers: each follows the `plan` or `execute` procedure inline
from a briefing, without invoking the skill or delegating further.

## Briefing contract

Brief properly or do not delegate. If the briefing would be longer than the work, do the work. Every
briefing states, in this order:

1. The goal in one sentence.
2. The file paths, symbols and commands already known, so nothing is rediscovered. For implementation
   work, the exclusive list of files the agent may change; every other file is off limits.
3. The constraints and standards that apply, naming the standards file the global or project
   `AGENTS.md` maps to the work. Quote the relevant project rules rather than describing them.
4. The validation command that proves the work, as the last instruction before the output contract.
5. The output contract.

## Output contract

End every briefing with an explicit cap and shape, for example: "Return at most 20 lines: each
finding as `file:line - claim`. No summary of what you read, no file contents, no restated
instructions." An agent given no contract returns a transcript.

## Continue, do not re-spawn

Follow up with an agent that already ran by continuing it; its context is intact. A fresh launch
starts cold and pays the whole discovery cost again. Once a search is delegated, do not also run it
in the main thread - wait for the result.

**Context budget per agent: size phases for 80-120k, hand off at ~150k, hard ceiling 200k.** Below
~100k a handoff costs more than it saves (a cold boot re-reads 30-60k). Check an agent's reported
token usage before every continuation. At ~150k the agent finishes its current step, writes a
handoff file (status, decisions, changed files, validation, exact next steps) under
`~/.agents/plans/<repo-name>/` and stops; a fresh agent is briefed from that file. Never continue an
agent past 200k. Never hand implementation to an agent that already spent its context on design.
A handoff re-spawn still counts against the cap.

## Capability by risk

Plans label each task's Risk as `mechanical`, `standard` or `contract` (definitions in the `plan`
skill). Where the harness allows a per-task model, assign the least capable model that clears the
task's Risk, using the harness binding below.

- Raise, never lower, a label the task text contradicts.
- Never downgrade a review, an audit, or a hard-class task (below).
- A delegated task that returns `NEEDS_CONTEXT` or `BLOCKED` is relaunched one Risk step up before
  you take it inline.
- With no per-task control, everything runs at the session default; Risk still sets how thorough the
  briefing is and how hard the result is verified.

**Hard class.** A task runs on the contract model only when it is hard-class: it changes behaviour
whose failure is silent or costly - auth and permissions, money, persisted-data integrity or
migrations, concurrency, idempotency or ordering, a security boundary, an external API or webhook
contract, third-party side effects, personal data or deletion, shutdown and retry behaviour, cache
invalidation - or it settles a design question the plan left open. These categories are hard-class
whether or not a gate exists, because the executor often writes the gate itself. The Planner marks
such a task `hard` with a one-line reason in the plan (see the `plan` skill), so routing is read from
the plan, not decided at launch. A `contract` label alone does not make a task hard-class: building a
contract that Key Contracts already specifies, outside those categories, is standard-class work.
When the label and this definition disagree, this definition wins and the launch line says why. Nearly every real plan carries a `contract` label somewhere, so
routing on the label alone sends nearly every plan to the most expensive model.

**Quality net for the standard model.** Quality on the cheaper model is held by process: (1) the
Planner pins every contract and a gate command per phase before execution; (2) the executor stops on
a red gate and reports `NEEDS_DECISION` rather than inventing; (3) the main thread reviews every
run's diff, and a diff that touches a hard-class area also gets one `critic` read; (4) escalate on
evidence - two failed gates on one phase, `NEEDS_DECISION` or `BLOCKED`, or review findings showing a
misread contract move that phase to the contract model, with the decision made first in the main
thread when it has the evidence. Check the effect against your own run transcripts (re-launch
rate, cost per run, context size); if the standard model's re-launch rate climbs clearly above the
contract model's, tighten this hard-class list instead of reverting wholesale.

## Claude Code binding

Each role binds to a named agent in `~/.claude/agents/`, an installed plugin, or a project's
`.claude/agents/` (which shadows a user agent of the same name). Always launch the named agent,
never `general-purpose`, when a role fits.

| Role | Agent | Model |
| --- | --- | --- |
| Searcher | `scout` | `haiku` |
| Planner | `architect` | `opus`, never overridden down |
| Implementer | `smith` | from Risk, below |
| Plan executor | `foreman` | from the risk class of its stretch, below |
| Reviewer | `critic` | `opus`, never overridden down |
| Refuter | `skeptic` | `opus` |
| Validator | `gatekeeper` | `haiku` |
| Browser verifier | `pilot` | `sonnet` |
| Designer | `michelangelo` | `opus`, never overridden down |

**Main thread.** The interactive session defaults to Opus. It owns task breakdown, consequential
decisions, integration, and final verification. Keep quick lookups and small edits inline when a
handoff would repeat work the session already holds. Use Haiku for bounded search and validation
with enough input or output to benefit from isolation. Bundle related routine steps into one
implementation assignment. Split work only at boundaries with independent ownership and checks.

**Resolve risk before handing off.** Decide changes to public contracts, permissions, data integrity,
and consequential failure modes in the main thread when it already has the evidence. Use
`architect` for a substantial standalone plan or a scoped decision that benefits from isolated
investigation. Use `michelangelo` for substantial UX decisions and `critic` when an independent
review is required. Give each specialist the question, relevant files, evidence, and acceptance
criteria. When only a specific design question is open, ask for a decision scoped to that question.

**Model per implementation assignment.** Default is Sonnet. Route a mechanical step to Haiku and
everything standard-class, including a `contract` task whose contract the plan already specifies, to
Sonnet. Opus runs only a hard-class stretch (see Capability by risk): name the hard-class task and
the reason in the launch line, in one line, before launching `smith` or `foreman` on Opus. Always set
the model explicitly on each `smith` and `foreman` launch. A whole-plan handoff is split into runs by
risk class: Sonnet for the standard stretches, Opus only for a stretch that contains a hard-class
task. Plan authorship and a historical Risk label alone never justify Opus. Keep a separable decision
in the main thread when it already has the context. Use a single Opus executor when a hard-class
decision is tightly coupled to the surrounding implementation and splitting would duplicate
discovery or weaken verification. Sonnet runs at its configured high effort; do not lower it to
save tokens.

**Run size.** A `foreman` run is a few phases of one risk class, sized by context (stop before
~150k), then reports. Start the next run fresh from the plan's ticked boxes. Continue the same agent
only within ~5 minutes of its last call or while its context is under ~100k: a subagent's prompt
cache lives 5 minutes, so a later continuation re-writes its whole context at full price.
`autoCompactWindow: 200000` in the `foreman` and `michelangelo` frontmatter is a backstop that stops
runaway growth; it does not replace the ~150k handoff rule above. `michelangelo` writes its spec
file before ~150k, because an auto-summary loses design detail.

**Designer runs.** `michelangelo` gets one design run and at most one review run per surface;
feedback goes back by continuing the same agent, not by launching a new one. Its briefing says to
read canvases and artifacts with targeted `read_file` and to change them with `edit_version`, never a
full `read_artifact` or a full republish when a small edit does it.

**Limit repeated context.** Brief with discovered paths and symbols, fixed decisions, scope,
and exact checks. Point to an existing plan or spec and identify the relevant sections. Fetch
bounded excerpts, targeted diffs, and failure-only output. For browser work, name the flow,
viewports, and needed evidence up front. Use screenshots when the verdict depends on visual
evidence. Return findings, changed files, or validation failures with references and keep raw
logs and tool output in the agent. Once the requested evidence is sufficient, end the run.

**Handle blockers by cause.** This replaces the shared automatic step-up rule in Claude Code.
Supply missing facts or files and continue the same agent. Resolve permission or environment
blockers at the source. Resolve a newly discovered consequential decision in the main thread
when it has the evidence, then continue the same agent with the decision in the brief. Start
a fresh run only when continuation is unavailable or a specific change in scope, capability,
or context makes it useful. State what changed before retrying.

**Forked skills.** `close-task` and `git-merge` run forked on `haiku` (`context: fork`, `model: haiku`
in their frontmatter). What they may fix and how their `ESCALATE` returns are handled is in
`model-escalation.md`.

**Continuation** uses `SendMessage` to the agent's name. A new `Agent` call is a re-spawn and counts
against the cap.

## OpenCode binding

The same named agents live in `~/.config/opencode/agents/`, generated from `~/.agents/agents/` by
`node ~/.agents/bin/sync-opencode-agents.mjs`. Edit only the source in `~/.agents/agents/`, then
re-run the script; never hand-edit the generated files. A project's `.opencode/agents/` shadows a
user agent of the same name. Launch them through the `subagent` tool with the agent name; use
`explore` or `general` only when no named agent fits.

Roles and default models match the Claude Code table, with `opus` -> `anthropic/claude-opus-5-5`,
`sonnet` -> `anthropic/claude-sonnet-5-5`, `haiku` -> `anthropic/claude-haiku-5-5`. The Risk-to-model
mapping above applies unchanged: pass the mapped ID in the `subagent` tool's `model` parameter on each
`smith` and `foreman` launch. Never pass a lower model to `architect`, `critic`, or `michelangelo`.

**Continuation** passes the earlier run's `sessionID` back to the `subagent` tool. A call without a
`sessionID` is a re-spawn and counts against the cap.

## Codex binding

The same nine named agents live in `~/.codex/agents/*.toml`, generated from `~/.agents/agents/`
by `node ~/.agents/bin/sync-codex-agents.mjs`. Edit the shared Markdown source, then rerun the
generator. Never hand-edit generated files. `--check` verifies that source and output agree.
Project `.codex/agents/` definitions take precedence over personal definitions of the same name.

| Role | Agent | Model | Reasoning |
| --- | --- | --- | --- |
| Searcher | `scout` | `gpt-6-luna` | `high` |
| Planner | `architect` | `gpt-6.2-sol` | `high` |
| Implementer | `smith` | from Risk, below | from Risk |
| Plan executor | `foreman` | from the risk class of its stretch | from Risk |
| Reviewer | `critic` | `gpt-6.2-sol` | `high` |
| Refuter | `skeptic` | `gpt-6.2-sol` | `high` |
| Validator | `gatekeeper` | `gpt-6-luna` | `high` |
| Browser verifier | `pilot` | `gpt-6.1-terra` | `medium` |
| Designer | `michelangelo` | `gpt-6.1-terra` | `medium` |

**Codex Risk to model:** `mechanical` -> `gpt-6-luna` / `high`,
`standard` -> `gpt-6.1-sol` / `medium`, `contract` -> `gpt-6.2-sol` / `high`.
One Risk step up means the next tier in that list. Never downgrade the fixed specialist models.
The generator translates Claude model names in descriptions and skill paths for Codex.
`smith` and `foreman` deliberately omit fixed model and reasoning fields: Codex custom-agent file
settings override spawn settings, so the parent selects their model and reasoning on every launch.

**Main thread.** Keep the user's configured primary model and reasoning. Follow the shared
delegation thresholds and caps; do not change the primary model to execute cheaper work.

**Launching.** Use the named custom agent when the spawn tool exposes agent selection. If the
current client exposes only generic `spawn_agent`, read the generated agent's `developer_instructions`
and include them with the complete briefing; set `task_name` to the specialist name and explicitly
pass the mapped model and reasoning. A task name alone does not load a custom agent. For that API,
use `fork_turns="none"` to apply explicit model overrides and preserve cold, bounded briefings.
Do not silently run all roles on the primary model. If a mapped model is unavailable, report it
and seek a compatible mapping rather than downgrading a specialist.
Do not launch an Astra subagent unless the user explicitly authorizes Astra in the current turn.
If the client hard-pins a named role to Astra, use the configurable spawn fallback with the mapped
model and role instructions if available. Otherwise handle the role inline and report the limitation.

**Continuation** uses `followup_task` with the earlier agent ID for idle agents, or `send_message`
for running ones, where those APIs exist. Do not re-spawn to send a follow-up.

**Limits.** `[agents]` enables subagents and caps concurrent spawned threads at 2; the shared
per-task lifetime cap and exemptions above still apply. Subagents inherit parent permissions and
MCP connections. Claude tool allowlists, denied tools, read-only roles, and the no-nesting rule are
translated into behavioral instructions; they are not separate Codex sandboxes or equivalent
tool-level enforcement. Skill and browser tooling resolve through the active Codex catalog.
Start a new Codex session after changing fleet configuration or delegation rules.
