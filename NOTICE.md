# NOTICE

This project is a derivative work of **supergoal** by Robert Courson:
https://github.com/robzilla1738/supergoal

Original work © 2026 Robert Courson, licensed under the MIT License (see `LICENSE`).

## What was reused (largely verbatim)

- The full Supergoal workflow: Stages 0–6.5 (available-context, intake/clarify, recon, deep
  think, decompose, write roadmap + phase specs, plan review + self-critique, pre-flight smoke
  check), the phase execution loop, the 3-strike failure recovery, and the final audit.
- All scripts (`detect-stack.sh`, `detect-env.sh`, `summarize-repo.sh`, `claim-run.sh`,
  `repo-state.sh`, `validate-phase.sh`) — portable bash, used unchanged.
- All templates (`ROADMAP.md`, `STATE.md`, `phase-goal.txt`, `PROTOCOL.md`).
- The reference docs (`planning-depth.md`, `phase-design.md`, `repo-state-comparison.md`) and
  the Supergoal transcript-block contract.

## What was changed for Hermes

- **Execution model.** Upstream runs under Claude Code / Codex `/goal` (a per-turn evaluator
  that auto-continues until an end-state condition holds). Hermes has no `/goal`. Stage 7 was
  rewritten to dispatch the run via one of three Hermes-native modes: in-session execution,
  per-phase `delegate_task`, or a background `cronjob`. The execution loop, failure recovery,
  and audit are otherwise unchanged.
- **Clarify tool.** `AskUserQuestion` references mapped to the Hermes `clarify` tool.
- **Memory.** Upstream reads/writes markdown files under `~/.claude/.../memory/`. This port
  uses the Hermes `memory` tool (durable facts injected each turn) plus a best-effort scan of
  on-disk `CLAUDE.md` / `AGENTS.md` / `SOUL.md`.
- **Paths.** Skill-directory detection updated from `~/.claude/skills/...` to
  `~/.hermes/skills/devops/supergoal/...`.
- **Reference rename.** `references/goal-format.md` (what `/goal` is) became
  `references/execution-model.md` (how a run executes on Hermes), keeping the host-agnostic
  transcript-block reference intact.

The MIT license and original copyright are preserved as required.
