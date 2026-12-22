---
name: minimal-change
description: Use when about to write or edit code. Keeps the change as small as possible - reuse or delete before adding, no unrequested abstractions, options, dependencies or refactors, match existing style.
---

# minimal-change

## When to use
- Any time you are about to add or edit code, config, or docs.

## Process
Take the first rung that fully solves the request:
1. Does it need to exist at all? Can the request be met by changing nothing, or by deleting?
2. Does the repo, standard library, or an existing dependency already do it? Reuse it.
3. Can a smaller edit to existing code do it? Make that edit.
4. Only then add new code: the minimum that works, in the repo's existing style.

Rules while editing:
- Touch only lines the request requires. Clean up only the mess your own change made.
- Notice unrelated bugs or dead code? Mention them in your reply. Do not fix or delete them.
- No new dependency, config option, abstraction, or "for later" hook unless asked.
- Never cut input validation at trust boundaries, security checks, or accessibility to save lines.
- Match naming, formatting, and patterns already present. Do not reformat untouched code.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "I will add a helper for reuse later." | Later is not requested. Inline it. |
| "While I am here, I will tidy this." | Unrequested diff noise hides the real change. Mention it instead. |
| "A config flag makes it flexible." | Every option is code to test and maintain. |
| "A library is quicker." | A dependency is permanent. Ask first. |

Red flags: diff touches files the plan did not list; new files for one-use logic; renamed or reformatted untouched code; the diff is larger than the explanation.

## Verification
- [ ] Every changed line traces back to the request.
- [ ] No new dependency, option, or abstraction that was not asked for.
- [ ] Unrelated findings are listed in your reply, not fixed.
- [ ] `git diff --stat` matches the files in your plan.
