# Model Escalation Standard

Applies to any skill or agent that runs on a cheaper model (for example a skill forked onto Haiku)
and can meet work beyond that model. A fixed rule decides what escalates, not the model's own
confidence: a weaker model tends to attempt a fix it cannot do reliably, so self-assessment is never
the trigger.

## Fix here - the mechanical class

Fix a finding or failure in place only when **every** condition holds:

- It is one of: a lint or formatting error; a typo or wording fix in copy or comments; an unused,
  missing or misordered import; or a type, test or build error whose exact fix the error message
  or the reviewer states (a rename, a missing argument, a wrong literal).
- The fix touches one file and about 15 changed lines or fewer.
- It adds no test, and changes no public signature, schema, migration, route, config, dependency,
  CI file, or anything the plan or project names as a contract.
- The fix passes the same validation on its first attempt.

## Escalate - everything else

- Any finding about behavior, logic, security, data, performance, architecture, or test design.
- A fix that failed validation once: revert it and leave the tree as you found it.
- Any doubt about which side of the line an item falls on.
- Never dismiss or defer a finding yourself. Deciding that a finding does not matter is a judgment,
  so it escalates too.

Stop before any irreversible step an escalated item gates (a merge, marking a task done), and return.

## Return contract

The escalating run ends with the block its skill defines, and that block always carries:

```
STATUS: ESCALATE
ESCALATE:
- <file:line or job> - <finding or failure, one line> - <condition it failed>
FIXED_HERE:
- <file:line> - <what changed> (uncommitted | pushed <sha>)
CONTEXT: <commands, job names, log locations the fixer needs>
NEXT: <the skill's continuation for the main session>
```

## Main session handling

When a forked skill returns `ESCALATE`, the main session handles it without asking the user unless
an item needs a product decision:

1. Decide each item: fix or dismiss with a one-line reason. A real defect in code this change
   adds or modifies is fixed in this change, and so is every small item worth fixing (no design
   decision, no new contract, a handful of lines or files). Dismiss what is not worth fixing at
   all. Defer to a follow-up ticket only for something big, under "Follow-ups and Backlog Growth"
   in the global `AGENTS.md`; the default is never to defer.
2. Fix by Risk (`plan` skill definitions): `contract` items inline; the rest go to one Implementer
   on `standard` Risk, all items in a single briefing with the exact file fence. A `NEEDS_CONTEXT` or
   `BLOCKED` result steps up one Risk, per the delegation standard.
3. Run the validation the skill names through the Validator.
4. Triage every `DEFERRED` item, if the skill returned any, before anything is offered: launch one
   `critic` with the item list, instructed read-only, to verify each claim against the code and
   return FIX (a real defect, or any small item worth fixing, to be included in this MR), FILE or
   DROP with a one-line reason. FILE is allowed only for something big in the three cases of
   "Follow-ups and Backlog Growth" (blocks a named next task, safety/money/security defect that
   cannot be fixed in the MR, or the user asked); everything else is FIX or DROP. Present at most one grouped FILE ticket to
   the user, and mention the DROP list in one line; never offer a list of tickets to pick from.
   The critic counts against the per-task cap. Quote the "Valid drop reasons" list below and the
   FILE criteria in its briefing, and pass earlier dismissals to it as claims to re-check.
5. Follow the skill's `NEXT` line - it says what the main session may push and when to re-invoke.

### Valid drop reasons

A review finding or follow-up candidate is dismissed (step 1) or marked DROP (step 4) only when one
of these holds, and the one-line reason names which:

- The claim is false: the code does not do what the finding says.
- It is already fixed on the current code.
- It contradicts a decision recorded in the plan, spec or code comments, which the reason cites.
- It has no correctness, reliability, security or maintainability cost - for example a pure style
  preference that matches the codebase's established pattern.
- It is not worth a change: pure style or naming, a speculative cost, or hardening of a path nothing
  reaches yet. Such an item is dropped even when it is true. A small item that is worth doing is
  fixed in this MR instead (step 1), and a big one is a ticket only under the FILE criteria.

That a problem predates this change, or lies outside this MR's scope, does not make a real defect
droppable, but it does not make it a ticket either: a real defect in code this change touches is
fixed here, and a defect elsewhere is filed only under the FILE criteria above.

`NEEDS_USER` means the run hit a decision only the user can make: ask the returned questions as
lettered choices, then re-invoke the skill with the answer as its argument.

Stop after two escalation rounds on the same skill run and report the remaining items to the user.

A forked cheap-model skill run counts like the Validator: exempt from the per-task subagent cap, at
most 3 per task run.
