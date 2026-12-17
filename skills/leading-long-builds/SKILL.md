---
name: leading-long-builds
description: Lead a multi-session build with an owner who reviews and workers who implement. Use when acting as lead across rotations, dispatching workers to worktrees, gating deploys, writing tests for timing-sensitive code, or handing off to the next lead.
---

# Leading long builds

Builds on `delegating-economically` (rungs, contracts) and `orchestrating-workers` (fan-out, ownership).
This skill covers the lead's job across many sessions: staying reachable, keeping one source of truth,
and not shipping what the owner hasn't seen.

## 1. Stay in turn

- Never block on a worker. Delegate, reply to the owner, act when the completion notification arrives.
- No foreground polling or sleeps to wait for workers, CI, or builds. Background the watch; move on.
- **Verify worker claims before relaying them.** Read the diff, rerun the named check, look at the screen.
  A confident summary is not evidence.

## 2. Workers

- Default workers to the economy model. Use the advanced model only for root-cause debugging
  or after an economy pass has failed on the same task.
- Worktrees start on the **default branch**, not the lead's branch. Give each worker the sha to check out.
- Pass any shared state the worker needs (issue-tracker location, env vars) explicitly in the prompt.
- **Dead worker:** inspect its worktree (`git status`, `git log`), WIP-commit what's there,
  then resume with a fresh worker pointed at that commit. Don't restart from scratch.

## 3. One review server

- Exactly one running instance for the owner to review. Workers use a reserved port range
  for their own previews and e2e runs, and stop them when done.
- **Show before tests.** Put built work on the review server as soon as it renders;
  tests run alongside or after. The owner's eye is the fastest gate.
- While design is still moving, run fast targeted checks (typecheck, related units, one spec at two widths).
  Run the full gates only before deploy.

## 4. Deploys

- A branch that auto-deploys on push needs the owner's explicit OK **per bundle**. An earlier OK doesn't carry over.
- Always name the remote and ref (`git push <remote> HEAD:<branch>`). A bare `git push` may go somewhere else.
- A CI-parity runner must mirror CI's inputs exactly, including secrets and private files CI injects.
  A local pass with different inputs proves nothing about CI.

## 5. Tests must not depend on machine speed

Slow runners are not an excuse; a test that fails on a slow machine is a wrong test.
- No sleeps, `waitForTimeout`, or wall-clock deadlines in gating tests. Wait on readiness signals
  the app exposes; drive animation with a controlled clock.
- Timing logic gets unit tests with injected `dt`: run at 60, 5 and 1 fps plus stalls, assert the same end state.
- Smoothness and perf tests run on real hardware and do not gate.
- Add a guard test that fails if gating specs reintroduce sleeps or deadlines.
- Prove the fix under CPU throttle (e.g. 6×) before calling it done.
- Never raise timeouts or quarantine to get green.

## 6. Handoff

At rotation, the next lead needs state, not history.
- **Snapshot:** one short file (~30 lines), overwritten each rotation: where things are, what's in flight
  with the owner, recent decisions and dead ends. Never append; archive old logs separately.
- **Work:** open tasks and pending owner decisions in an issue tracker, claimed and closed as you go.
  (A local tracker such as beads works; optional, still on trial.)
- **Rules:** durable preferences go to memory or global config, not the snapshot.
