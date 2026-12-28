---
name: work-loop
description: Use to plan work that runs in a loop until it is verified, attended or while the user is away (AFK), and to resume work from an earlier session. Defines the plan, progress and review files, and what one unattended session may do.
---

# work-loop

## When to use
- The user wants work to continue without them, or a goal needs more than one session.
- A session starts and `docs/satchel/plan.md` has open tasks.
- `loop.sh` started you and named a session type below.

## State files (in `docs/satchel/`)
- `plan.md`: `# Plan: <goal>`, then `## Done when` (testable criteria), `## Tasks`, `## Decisions`, `## Questions`.
  Task lines: `- [ ] <task>. Accept: <command or observable result>`; `[x]` is done, `[!]` is blocked on the user.
- `progress.md`: per session, 3 lines at most: what changed, what was learned, what is next. Newest last.
- `review.md`: the last review; one line reads `Verdict: pass` or `Verdict: changes`.

## Process
**Prepare (with the user).**
1. Write `plan.md`. Each task fits one session, is ordered by dependency and has its own check. The first task of a new project is a running skeleton with one passing test.

   Before replacing a finished `plan.md`, confirm that its lasting decisions, known limits and how the system works reached the project's docs; git history keeps the old plan. If its latest version is not committed (untracked, ignored or changed), ask before replacing it.

   When the plan makes a lasting decision, adds or removes a known limit, or changes how the system works, its last task copies the lasting decisions, known limits and how the system works into the project's existing docs or ADR folder (`docs/design.md` if there is none) and links them from the README, with its own `Accept:` check. Also add to `Done when`: "The project's docs match the final code, the lasting decisions and the known limits." In a repo the user only studies, skip the copying and that line.

2. Write `.satchel/verify.sh`: the repo's real test, lint and build commands, `set -e`, no network, exit non-zero on failure. Run it and show the output. For an empty repo, agree the stack and create the skeleton first.
3. Get approval for both. The user commits, then runs `sh .satchel/loop.sh`. Never start the loop yourself.

**work session (unattended).**
1. Read `plan.md`, the end of `progress.md`, and `git log --oneline -10`. If told the last round failed, read the log and fix the cause first.
2. Take the first open task only. Its approval was given when the user started the loop, so do not wait for a go-ahead.
3. Test first where the behaviour is clear, then `minimal-change`. Run the task's check and `.satchel/verify.sh`.
4. Passed: mark `[x]`. Needs a user decision, a secret, a purchase, a new service or anything hard to undo: mark `[!]`, put the question and your default in `## Questions`, leave the code working. Never guess.
5. Add the `progress.md` entry and end. Do not commit, push or start another task; the script commits.

**review session (unattended).**
1. You did not write this code. Review `git diff <start commit>` with `review-diff`, and check every `Done when` line by running it.
2. Write `review.md`. For each confirmed bug, unmet criterion, or weakened or missing test, add a `- [ ]` task to `plan.md` and use `Verdict: changes`. Skip style. Otherwise use `Verdict: pass`.
3. Change nothing outside `docs/satchel/`.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "The check is wrong, I'll adjust it." | `verify.sh`, the hooks and `Done when` are sealed; a change stops the loop. Block the task. |
| "I'll do the next task too." | One task per session keeps the context fresh and each commit easy to undo. |
| "Nearly works, mark it done." | Only a passing check closes a task. |

## Verification
- [ ] Every closed task's check ran after the last edit.
- [ ] `plan.md` and `progress.md` tell a new session where to continue.
