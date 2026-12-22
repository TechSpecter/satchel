---
name: review-diff
description: Use to review a diff, yours or someone else's, before it is accepted. Checks for bugs, security problems, over-engineering and missing tests, and reports findings with file:line evidence.
---

# review-diff

## When to use
- After finishing a change, before saying done.
- When asked to review a branch, PR, or working-tree diff.

## Process
1. Get the diff: `git diff` plus `git diff --staged`, or `git diff <base>...HEAD`. If it is empty, say so and stop.
2. Read the changed files around each hunk, not only the hunk.
3. Check each category and note what you checked:
   - **Bugs**: wrong conditions, off-by-one, null/empty cases, error paths, concurrency, resource leaks, changed behaviour of callers (grep the callers).
   - **Security**: secrets, injection, unvalidated input, path traversal, auth bypass, unsafe deserialization, new network or install steps.
   - **Over-engineering**: unrequested abstraction, options, dependencies, refactors, files unrelated to the task.
   - **Tests**: new behaviour with no test, tests that cannot fail, weakened or skipped tests.
4. Verify before reporting. Confirm each finding by reading the code or running something. Drop what you cannot confirm, or label it unverified.
5. Report by severity (blocking, should fix, nit), each as `file:line`, the problem, and the evidence. Say "no findings" if none. No praise padding.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "The diff looks small, skip the callers." | Small diffs break distant callers. Grep. |
| "Tests pass, so it is fine." | Passing tests only cover what they test. |
| "I wrote it, so I know it is right." | That is the case needing review most. |
| "Add a few nits to look thorough." | Noise buries the real finding. |

Red flags: findings without file:line; claims you did not check; reviewing only the hunk; nothing said about tests.

## Verification
- [ ] All four categories were checked, and the report says so.
- [ ] Each finding cites file:line and evidence.
- [ ] Unconfirmed items are labelled unverified.
- [ ] You ran or named the project's tests (see `verify-done`).
