---
name: explain-repo
description: Use to understand and explain an unfamiliar codebase or a software concept - purpose, architecture, data flow, design patterns, clean-code practice, system-design ideas - with file:line evidence and a suggested reading order.
---

# explain-repo

## When to use
- You cloned a repo and want to know what it does and how it is built.
- Someone asks "how does X work here?", "which patterns does this use?", or "explain <concept> using this code".

## Process
1. **Orient (read, don't guess).** README, CONTRIBUTING, docs/, the manifest files (`package.json`, `go.mod`, `pyproject.toml`, `pom.xml`, `Cargo.toml`), Dockerfile and compose files, CI config. Note the language, framework, runtime, data stores and how to run and test it.
2. **Map.** List the top two folder levels with `git ls-files | cut -d/ -f1-2 | sort | uniq -c`. Name each area's responsibility. Find the entry points: main, server bootstrap, CLI, handlers, jobs, exported API.
3. **Trace.** Pick 1-2 real flows (a request, a command, a job). Follow them through the code, writing each hop as `path:line`. Note where data is validated, transformed and stored.
4. **Patterns.** Name a pattern only where you can point to it, for example: layered or hexagonal, repository, adapter, strategy, observer or events, factory, middleware chain, CQRS, saga, outbox. Say why it is used here and whether it pays off.
5. **Clean code.** Sample 3-5 core files and comment on naming, function size, cohesion, coupling and dependency direction, error handling, test style. Give examples and counter-examples with `path:line`.
6. **System design.** Point out the concepts the repo shows: caching, queues, idempotency, pagination, rate limits, consistency, sharding, retries. For each, give the definition in one line and where it lives.
7. **Concept-only questions.** Give a definition, the problem it solves, when to use it, when not to, a minimal example and the trade-offs. Ground it in this repo if a real instance exists.
8. **Hand off.** Name the diagrams worth drawing (context, request flow, deployment) for the diagrammer.

Output skeleton: summary → component table → key flows → patterns and practices → concepts to learn → reading order → open questions.

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "The folder is called services, so it is microservices." | Names mislead. Trace the code. |
| "Looks like the repository pattern." | Point at the file or don't claim it. |
| "README says X." | READMEs go stale. Check it against code. |
| "I'll describe every file." | Readers need the 20% that explains 80%. |

Red flags: claims without `path:line`; patterns named from folder names; no traced flow; explaining code you did not open.

## Verification
- [ ] Every architectural claim cites `path:line` or a command's output.
- [ ] At least one flow is traced end to end.
- [ ] Observed, inferred and assumed claims are visibly separated.
- [ ] Unknowns are listed, not filled in.
