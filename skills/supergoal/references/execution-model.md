# Execution model reference (Hermes)

## How a Supergoal run executes on Hermes

Upstream supergoal runs under one `/goal` slash command — a measurable end-state condition
that a fast per-turn evaluator checks against the transcript, auto-continuing the agent until
it holds. **Hermes has no `/goal` and no per-turn evaluator.** This port keeps the identical
on-disk contract and transcript blocks, but the run is driven one of three ways (chosen in
Stage 7):

1. **In-session (default).** After plan confirmation, the agent reads `<run-root>/PROTOCOL.md`
   and runs the phase loop directly in the current session — phase by phase — until
   `SUPERGOAL_RUN_COMPLETE`. The agent itself is the loop; there is no external evaluator, so
   the agent must not stop early: it advances through every phase and the final audit unless a
   3-strike `FAILURE_HANDOFF` / `AUDIT_HANDOFF` or a user message interrupts.
2. **Per-phase delegation.** Each phase is run by a `delegate_task` leaf subagent
   (toolsets `["file","terminal"]`) given the phase spec + PROTOCOL as `context`; it returns the
   VERIFY/DONE receipt. The main session stays orchestrator: updates STATE, sequences phases
   (never two file-overlapping phases in parallel), runs the audit.
3. **Background (unattended).** A one-shot `cronjob` whose prompt points the executor at
   `<run-root>` and its PROTOCOL.md. Same on-disk loop, no human watching.

Key implications (all three modes):

1. **Artifacts on disk, short context.** Phase work lives in `phases/phase-N.md`, read from
   disk — never stuffed into one giant prompt. State lives in `STATE.md`. This keeps context
   lean across a long run and lets a delegated/background executor with zero chat history run
   the loop identically.
2. **The transcript is the proof.** The executor must print the named blocks below
   (`SUPERGOAL_PHASE_START/VERIFY/DONE`, `AUDIT_*`, `SUPERGOAL_RUN_COMPLETE`). They are how you
   (watching) and any orchestrator confirm progress, and they are the durable completion
   signal — mirrored by `STATE.md` Status.
3. **Completion condition.** The run is done when `SUPERGOAL_RUN_COMPLETE` has been printed,
   with one `SUPERGOAL_PHASE_DONE` per phase, `AUDIT_COMPLETE` before it, and no
   `FAILURE_HANDOFF` / `AUDIT_HANDOFF` outstanding. `STATE.md` Status=COMPLETE is the
   on-disk equivalent.

## The run contract (what the executor does)

```
Execute all phases of <run-root>/ROADMAP.md sequentially.
Read <run-root>/phases/phase-N.md for each phase; do the work;
run mandatory commands; print SUPERGOAL_PHASE_VERIFY then
SUPERGOAL_PHASE_DONE for each phase; follow the failure-recovery
protocol in <run-root>/PROTOCOL.md if any criterion fails. After
the last phase, run the FINAL AUDIT in <run-root>/PROTOCOL.md (re-verify
against <run-root>/ROADMAP.md; re-run aggregated mandatory commands;
spot-check criteria; on gaps, write <run-root>/phases/audit-fix-<round>.md
and execute inline). Only after AUDIT_COMPLETE, print
SUPERGOAL_RUN_COMPLETE.
```

`<run-root>` is this run's namespaced artifact dir, e.g. `.supergoal/add-dark-mode-Ab3Kx9`.
In delegation/background modes, substitute the concrete path into the executor's instructions.

## Required transcript blocks (Supergoal-specific)

The phase specs and PROTOCOL.md require the agent to print these named blocks during execution. They are what the human-readable evaluator (you, watching) AND the host evaluator both rely on.

### `SUPERGOAL_PHASE_START` (once per phase, at execution start)

```
SUPERGOAL_PHASE_START
Phase: <N> of <total> — <name>
Task: <one-line from ROADMAP.md>
Type: <greenfield|brownfield|bugfix|refactor|ui>
Mandatory commands: <comma-separated list>
Acceptance criteria: <count>
Evidence required: <comma-separated types>
Depends on phases: <list, or "none">
```

### `SUPERGOAL_PHASE_VERIFY` (once per phase, before DONE)

```
SUPERGOAL_PHASE_VERIFY
Acceptance:
- <criterion 1>: <pass|fail> — <evidence>
- <criterion 2>: <pass|fail> — <evidence>
...
Engineering:
- build: <pass|fail>
- typecheck: <pass|fail>
- lint: <pass|fail|pre-existing>
- tests: <pass|fail|N pre-existing>
Cleanliness (grep `repo-state.sh added-lines` vs Baseline ref — incl. uncommitted + untracked; non-zero unless phase spec sets "Cleanliness override:"):
- debug prints added (console.log / print / etc.): <count>
- session TODO/FIXME added: <count>
- dead imports added: <count>
Files changed: <count>
Notable diffs:
- <file>: <one-line summary>
```

### `MEMORY_SAVED` (once per phase, between VERIFY and DONE)

```
MEMORY_SAVED: <memory-name>     (or "none — nothing non-obvious this phase")
```

### `SUPERGOAL_PHASE_DONE` (once per phase, final block of the phase)

```
SUPERGOAL_PHASE_DONE
Phase <N> complete. STATE.md updated.
```

### `AUDIT_START` (once per audit round, after the last phase)

```
AUDIT_START
Round: <1|2|3>
Phases to verify: <N>
Criteria to re-check: <count>
Commands to re-run: <comma-separated, deduplicated set>
```

### `AUDIT_VERIFY` (once per audit round, after re-checks complete)

```
AUDIT_VERIFY
Per-phase completeness:
- Phase 1: <DONE present | DONE missing>
- Phase 2: ...
Re-run mandatory commands:
- <cmd>: exit <code> — <last line>
- ...
Acceptance criteria spot-check:
- Phase 1 / "<criterion>": <pass | fail | trust-prior-verify> — <evidence>
- ...
Deliverables (complete-working-tree check vs Baseline ref via repo-state.sh):
- Phase 1 / "<deliverable bullet>": <present | missing> — <repo-state.sh deliverable evidence>
- Phase 2 / "<deliverable bullet>": <present | missing> — <evidence>
- ...
Summary: <pass count> pass, <fail count> fail, <trust count> trust-prior, <missing count> deliverable-gaps
```

### `AUDIT_GAPS` (only if gaps found this round)

```
AUDIT_GAPS
Round: <N>
Gaps:
- <gap 1>: <details>
- <gap 2>: <details>
Writing fix spec at <run-root>/phases/audit-fix-<N>.md, executing inline.
```

### `AUDIT_COMPLETE` (zero gaps — emit before SUPERGOAL_RUN_COMPLETE)

```
AUDIT_COMPLETE
Rounds: <N>
Phases re-verified: <count>
Commands re-run clean: <count>
Acceptance criteria: <pass count> pass / <0> fail / <trust count> trust-prior
Deliverables: <present count> present / <0> missing
Audit coverage: <re_verified> re-verified / <trust> trust-prior (<pct>%)
```

### `AUDIT_HANDOFF` (3 audit rounds all failed — stop)

```
AUDIT_HANDOFF
Round: 3
Persistent gaps:
- <gap>
- ...
Three audit rounds attempted; fix specs at <run-root>/phases/audit-fix-{1,2,3}.md
Suggested next move: <one line>
STATE.md updated to BLOCKED.
```

### `SUPERGOAL_RUN_COMPLETE` (once, after AUDIT_COMPLETE)

```
SUPERGOAL_RUN_COMPLETE
[⚠ Audit coverage: <re_verified> re-verified, <trust_prior> trust-prior (<pct>%). Eyeball UI/UX before merging.]   ← only when trust-prior fraction > 30%
Audit coverage: <re_verified> re-verified, <trust_prior> trust-prior (<pct>%).
All <N> phases complete. Audit passed in <rounds> round(s).
Summary: <5 lines max — what shipped, what changed, what to verify manually>
```

The first banner is **only** printed when trust-prior is more than 30% of total checks. Below 30%, only the plain `Audit coverage:` line appears — same honesty, no false alarm.

## Failure blocks (used by recovery protocol)

### `FAILURE_PROBE` (first failure)

```
FAILURE_PROBE
Phase: <N> — <name>
Failed criterion: <text>
Tried: <what was attempted>
Hypothesis: <root cause guess>
Next: auto-retry with probe injected
```

### `FAILURE_ESCALATE` (second failure — fix spec)

```
FAILURE_ESCALATE
Phase: <N> — <name>
Failed criterion: <text>
Retry probe history:
  attempt 1: <summary>
  attempt 2: <summary>
Writing fix spec at <run-root>/phases/phase-<N>.fix.md
```

### `FAILURE_HANDOFF` (third failure — stop)

```
FAILURE_HANDOFF
Phase: <N> — <name>
Failed criterion: <text>
Three attempts tried:
  1. <summary>
  2. <summary>
  3. <fix spec summary>
Suggested next move: <one line>
STATE.md updated to BLOCKED. User intervention required.
```

## Anti-patterns

- **Don't stuff long task content into the `/goal` argument.** Use a short condition; put work in files.
- **Don't make conditions the evaluator can't verify from the transcript.** "Tests pass" is wrong (evaluator can't run tests); "`SUPERGOAL_PHASE_DONE` printed for all phases" is right.
- **Don't chain `/goal` commands across sessions.** One run = one `/goal`. The agent loops internally inside that session.
- **Don't skip evidence to save space.** Files have no char budget — be exhaustive.
