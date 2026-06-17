# supergoal-hermes

A [Hermes Agent](https://github.com/NousResearch/hermes) port of
[supergoal](https://github.com/robzilla1738/supergoal) by Robert Courson — plan and
autonomously build a software task end-to-end: recon the codebase, apply preloaded memory,
decompose into the right number of verifiable phases, get **one** confirmation, then execute
every phase to completion with auto-retry, fix-spec recovery, a final audit, and per-phase
memory writeback.

## Why it's a redraft, not a copy

Upstream supergoal is built for Claude Code / Codex, whose `/goal` slash command runs a
**per-turn evaluator** that auto-continues a fresh session until an end-state condition holds.
**Hermes has no `/goal`.** This port keeps the entire planning pipeline (Stages 0–6.5) and the
on-disk run contract intact, and replaces only the execution model:

| Upstream (Claude Code / Codex) | This port (Hermes) |
|---|---|
| `/goal` + per-turn evaluator | Three execution modes: **in-session** (default), **per-phase `delegate_task`**, **background `cronjob`** |
| `AskUserQuestion` tool | Hermes `clarify` tool |
| `~/.claude/.../memory/*.md` dirs | Hermes `memory` tool (+ on-disk `CLAUDE.md`/`AGENTS.md`/`SOUL.md` best-effort scan) |
| `~/.claude/skills/...` paths | `~/.hermes/skills/devops/supergoal/...` |
| User pastes a `/goal` line | Agent dispatches the run itself after confirmation |

Everything else — namespaced run dirs, the recon/think/decompose pipeline, the Polish &
Harden phase, the 3-strike failure recovery, the final audit that re-verifies against the
original ROADMAP, the transcript markers — is preserved.

## What's here

```
skills/supergoal/
  SKILL.md                     # the workflow (Hermes-adapted)
  scripts/                     # detect-stack, detect-env, summarize-repo, claim-run,
                               #   repo-state, validate-phase  (portable bash, unchanged)
  templates/                   # ROADMAP.md, STATE.md, phase-goal.txt, PROTOCOL.md
  references/                  # execution-model.md (Hermes), planning-depth, phase-design,
                               #   repo-state-comparison
```

The `scripts/` are stock bash and run unchanged on macOS/Linux.

## Install

```bash
git clone https://github.com/nickgogerty/supergoal-hermes.git
cd supergoal-hermes
./install.sh                 # -> ~/.hermes/skills/devops/supergoal/
./install.sh --dry-run       # preview
hermes skills list | grep supergoal
```

Target a non-default profile with `HERMES_HOME=/path ./install.sh`.

## Use

Say **"supergoal: \<what you want built\>"**, or any strong-autonomy phrasing —
"plan and ship X and don't stop until it's done", "build this fully, every aspect perfect",
"I don't want to babysit this". The skill loads, runs recon + planning, asks its clarifying
questions, shows you the plan for **one** confirmation, then executes.

Two human gates only: clarifying questions (Stage 1) and plan review (Stage 6). Everything
after runs autonomously.

## Execution modes

Chosen at dispatch (Stage 7):

- **In-session (default)** — the agent runs the phase loop here, phase by phase. You watch.
- **Per-phase delegation** — each phase runs in a `delegate_task` subagent; the main session
  orchestrates. Good for heavy/independent phases. (Never runs two file-overlapping phases in
  parallel.)
- **Background** — a one-shot `cronjob` runs the on-disk loop unattended.

## Attribution

Derived from [robzilla1738/supergoal](https://github.com/robzilla1738/supergoal) (MIT).
Original concept, workflow, scripts, and templates © Robert Courson. Hermes adaptation by
Nick Gogerty. See [`NOTICE.md`](./NOTICE.md). Licensed MIT — see [`LICENSE`](./LICENSE).
