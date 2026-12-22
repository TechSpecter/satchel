---
name: plan-first
description: Use before any non-trivial task, or any change touching more than 3 files or hard to undo. Produces a short plan from the real code and waits for approval before editing.
---

# plan-first

## When to use
- The task needs edits to more than 3 files, a new dependency, a schema/config/infra change, a delete, or anything hard to undo.
- Skip for a one-file, easily reverted fix (typo, single clear bug).

## Process
1. Restate the task in one sentence.
2. Read the code first. Find the real files, commands, and existing patterns. Do not plan from memory.
3. List assumptions. Mark each as verified (with file:line) or unverified.
4. List the files you expect to touch, one line of intent each, and files you will not touch.
5. Name the smallest approach. Mention an alternative only if it changes cost or risk.
6. Name how you will verify, using the repo's real test/lint/build command (see `verify-done`).
7. If anything is ambiguous, run `ask-dont-guess` now.
8. Stop. Wait for the go-ahead. Do not edit until you have it.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "It is obvious, I will just start." | Obvious tasks still touch surprising files. Listing them takes one minute. |
| "A plan will annoy them." | A wrong 10-file change annoys them more. |
| "I will plan as I go." | That is how scope creeps. Write the file list first. |
| "I already know this codebase." | You know a guess of it. Read the files. |

Red flags: a plan with no file paths; paths you never opened; no verification step; editing before approval.

## Verification
- [ ] The plan names real files that you opened or searched for.
- [ ] Each assumption is marked verified or unverified.
- [ ] A verification command is named, taken from the repo.
- [ ] You stopped and received approval before editing more than 3 files.
