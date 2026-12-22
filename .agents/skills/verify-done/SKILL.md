---
name: verify-done
description: Use before claiming a task is done, fixed, or passing. Detects the project's real test, lint and build commands from the repo, runs them, and reports the actual output.
---

# verify-done

## When to use
- Before saying "done", "fixed", "works", or "passing".
- Before committing or handing back work.

## Process
1. Find the project's real commands. Look, in this order, until you have them:
   `package.json` scripts, `Makefile`, `pyproject.toml`/`tox.ini`/`noxfile.py`, `go.mod` (`go test ./...`), `Cargo.toml`, `justfile`, CI config (`.github/workflows`, etc.), `README`/`CONTRIBUTING`.
2. Never invent a command. If you cannot find one, ask the user (see `ask-dont-guess`).
3. Run the narrowest check covering your change first, then the full test, lint, and build commands the project defines.
4. Read the output. Do not assume exit code 0 means your change was exercised: confirm the relevant tests ran.
5. Report the command, the result, and the key lines of real output (counts, failures).
6. If something fails, fix it or report it. Do not claim done. Do not weaken or skip tests to get green.
7. If nothing can be run (no tests, no tooling, no permission), say exactly that. Say what you checked by reading instead.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "It compiles in my head." | Run it. |
| "The tests passed earlier." | Earlier is before your last edit. Re-run. |
| "The failure is unrelated." | Show that with output, or report it as failing. |
| "I will mark the flaky test skipped." | That hides a signal. Ask first. |
| "`npm test` is probably the command." | Read `package.json`. |

Red flags: "should work"; a command you did not find in the repo; summarising output you did not read; done declared with failing or unrun checks.

## Verification
- [ ] Commands came from files in this repo, and you can name the file.
- [ ] You ran them after your final edit.
- [ ] Your report contains real output, not a paraphrase.
- [ ] Failures or unrunnable checks are stated plainly.
