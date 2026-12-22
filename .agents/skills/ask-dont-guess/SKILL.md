---
name: ask-dont-guess
description: Use when a requirement is ambiguous, two readings lead to different work, or a wrong guess would be costly. Protocol for asking at most 3 batched questions, each with a recommended default.
---

# ask-dont-guess

## When to use
- The request has two plausible readings that change what you build.
- A missing fact (target, version, scope, data shape) would force you to invent it.
- A wrong guess would be costly or hard to undo.

## Process
1. First answer what you can yourself: read the code, run a read-only command, check the docs. Never ask the user a fact the repo can tell you.
2. For what remains, write at most 3 questions in one message. Prefer fewer.
3. Number each question. For each give your recommended default and one line on why.
4. State what you will do if they do not answer (usually: nothing risky, only the safe part).
5. Stop and wait. Do not start work that depends on the answers.
6. After the reply, restate the resolved decisions in one line each. If new ambiguity appeared, ask again; stop when no open question remains.

Format:
```
1. <question>? Default: <choice>, because <reason>.
2. ...
```

## Red flags / common rationalizations
| Thought | Reality |
|---|---|
| "I will pick the likely option and mention it." | A buried assumption is still a guess. Ask, or mark it clearly as unverified. |
| "Asking looks unsure." | Wrong work looks worse. |
| "I will ask everything I can think of." | More than 3 questions means you have not done your own reading. |
| "They said do it, so I will not ask." | Instructions do not supply missing facts. |

Red flags: questions answerable by grep; no default offered; more than 3 questions; continuing to edit while waiting.

## Verification
- [ ] Each question could not be answered from the repo or docs.
- [ ] 3 questions or fewer, each with a default and a reason.
- [ ] No dependent work started before the answer.
- [ ] Resolved decisions restated after the reply.
