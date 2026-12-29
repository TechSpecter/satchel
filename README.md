# satchel

A lean agent kit that works across tools. It contains one rulebook (`AGENTS.md`), 15 roles, 11 method skills, one safety hook, and four scripts, one of which works through a plan while you are away. Install it into any repo, and Claude Code, Codex, OpenCode, Antigravity (`agy`) and Copilot CLI all get the same rules, roles and guardrails.

You only ever edit the kit (`.agents/`, `AGENTS.md`). `sync.sh` generates each tool's own files from it.

You don't have to name roles or skills. `AGENTS.md` tells the agent to match each request to the right ones and say what it picked. You still can: `/security`, `/reviewer`.

## Install

```sh
git clone https://github.com/TechSpecter/satchel.git ~/Code/satchel  # once
sh ~/Code/satchel/install.sh                  # asks for the target path
sh ~/Code/satchel/install.sh ~/Code/some-repo # or pass the path
```

What install does, in order:
1. If the folder is missing, it asks to create it. If the folder is not a git repo, it tells you (without git, the Codex and Antigravity hooks work only when the tool is started in the install folder).
2. It copies `.agents/` and `.satchel/` (sync, check, loop, hook). A new project without a `.gitignore` gets one that covers `.env`, keys and backups.
3. It handles `AGENTS.md`:
   - **No `AGENTS.md`:** creates one with an empty "This repo" section on top and the satchel rules in a marked block below it.
   - **You already have one:** asks to append the satchel block. Your text is kept and a backup is made.
   - **Re-run:** replaces only the block.
4. It runs `sync.sh` to generate the files for each tool. It never overwrites your own `CLAUDE.md`, settings or hook files; it prints `NEEDS ACTION` with the line to add instead.
5. It offers to hide satchel from `git status` in this clone only (`.git/info/exclude`).
6. It writes `.satchel/manifest`, the list of the files it added, except `AGENTS.md`, `CLAUDE.md` and the settings and hook files, which you remove by hand.

Any other file that already exists and differs is overwritten only if you answer `y`, and is backed up as `<file>.bak.<time>` first.

After install, every time: run `sh .satchel/check.sh` in the target. It should print `check: OK`.

## Repos that already have their own setup

If the repo has its own agents, skills or rule files, install assesses it first: what you have, what has the same name, what you lack, whether a `PreToolUse` hook exists, and which option it recommends. Nothing is written until you choose. A repo with only an `AGENTS.md` is treated as plain.

| Choice | What happens |
|---|---|
| 1. Keep (default, also when there is no answer) | Nothing is written |
| 2. Replace (type `replace`) | Your agents, roles, skills and rules move to `.satchel/backup-<time>/`, then the full install runs. Your `AGENTS.md` text and settings stay. Refused while those files have uncommitted changes |
| 3. Combine | Yours stay. Adds the method skills you lack (you can leave some out), a short skill list in `AGENTS.md`, the scripts, and, if you say `y`, the hook entry in `.claude/settings.json`. No satchel roles or rules |

For scripts: `sh install.sh --mode keep|replace|combine <repo>`. A re-run keeps the mode it used.

**Merging the overlaps.** The installer cannot compare two sets of instructions, so combine writes `.satchel/adopt/MERGE.md` with satchel's originals beside it. Tell your agent: *"Follow .satchel/adopt/MERGE.md."* It compares each pair, proposes keep, merge, add or skip, waits for your approval, applies it in your repo's layout and runs your repo's checks.

**To undo a replace,** run the removal steps in scenario 6 and then `cp -R .satchel/backup-<time>/. .`. **To undo the hook entry,** delete it from `.claude/settings.json`, or restore the `.bak` file.

## Scenarios

### 1. Learn a public repo (explain the architecture and draw diagrams)

```sh
git clone --depth 1 https://github.com/<org>/<repo> ~/study/repo
sh ~/Code/satchel/install.sh ~/study/repo     # answer y to "hide satchel files from git status"
cd ~/study/repo && claude --agent orchestrator   # or any tool, see below
```
Ask: *"Explain this repo: what it does, its architecture, the main request flow, the design patterns and clean-code practices it uses, and the system-design ideas I can learn from it. Then draw the diagrams."*

The **Explain** flow runs repo-explainer → diagrammer → content-validator → challenger. You get:
- `docs/satchel/architecture.md`, with every claim citing `file:line`;
- `docs/satchel/diagrams/*.html` (open in a browser; they work offline);
- a fact-check verdict;
- a "what's missing" list.

Shorter asks:
- *"Explain how authentication works here."* (repo-explainer)
- *"Explain the outbox pattern using this code."*
- *"Draw the deployment diagram."* (diagrammer)

### 2. Your existing project (features, fixes, reviews)

```sh
sh ~/Code/satchel/install.sh ~/Code/my-app    # answer y to append to your AGENTS.md; n to hide from git
cd ~/Code/my-app && sh .satchel/check.sh
git add AGENTS.md CLAUDE.md .agents .satchel .claude .codex .opencode .github && git commit -m "Add satchel"
```
Commit it so your team and CI share the same rules. Then fill in **This repo** at the top of `AGENTS.md` (what it is, plus the run, test, lint and build commands), or ask the agent: *"Find our real test, lint and build commands and propose the 'This repo' section."* These are the most valuable five lines in the repo: agents stop guessing commands.

Typical asks:

| You want | Ask (or run the role) |
|---|---|
| Change existing code | *"Add pagination to GET /orders."* The orchestrator runs repo-explainer → software-architect → developer → qa → security → reviewer → challenger |
| A quick fix | `/developer fix the null check in src/cart.ts:42` |
| Review your diff | `/reviewer`, then `/challenger` |
| Security pass | `/security review the login flow` |
| Infra review | *"Review our Terraform and k8s."* (Infra flow: cloud-infra → sre → security → challenger) |

(`/role` is the Claude Code, Antigravity and Copilot form. In Codex use `$role`, and in OpenCode use `@role`.)

### 3. A brand-new repo

```sh
sh ~/Code/satchel/install.sh ~/Code/new-thing  # creates the folder if you say y
cd ~/Code/new-thing && git init
claude --agent orchestrator                    # or any tool
```
Ask: *"I want to build <idea>. Run the new-feature flow."* The flow is product-manager → designer (if there's UI) → solution-architect (if there are integrations or cost questions) → software-architect → security → developer → qa → reviewer → challenger. You approve once, after the design and before any code; developer, qa and reviewer then repeat until the checks pass. The brief, design, plan and progress are saved in `docs/satchel/`. Once the stack exists, fill in "This repo" in `AGENTS.md` and let the agent propose `.satchel/verify.sh`.

### 4. Update satchel in a repo

```sh
cd ~/Code/satchel && git pull
sh install.sh ~/Code/my-app      # unchanged files are skipped; the AGENTS.md block is refreshed
```

### 5. Change a role or skill for one repo only

Edit `.agents/agents/<role>.md` in that repo, then run `sh .satchel/sync.sh` and `sh .satchel/check.sh`. `check.sh` fails if you forget the sync. A later `install.sh` will ask before overwriting your edit. To change it everywhere, edit the kit instead (see "Change the kit").

### 6. Remove satchel from a repo

```sh
cd ~/Code/my-app
xargs rm -rf < .satchel/manifest
find .agents .claude .codex .opencode .github/agents .github/hooks .satchel -depth -type d -empty -delete 2>/dev/null
```
Then:
- delete the satchel block in `AGENTS.md`, between `<!-- satchel:begin` and `<!-- satchel:end -->`;
- delete any `*.bak.*` backups you no longer need;
- remove the `# satchel` lines from `.git/info/exclude`.

The command also leaves these files. Delete each one only if it holds nothing of your own; otherwise remove just the satchel line or hook entry:
- `CLAUDE.md` (the line `@AGENTS.md`)
- `.gitignore` and `.satchel/verify.sh`, if you no longer want them (and the `.satchel/loop/` logs)
- `.claude/settings.json`
- `.codex/hooks.json`
- `.agents/hooks.json`
- `.github/hooks/satchel.json`

It also leaves `docs/satchel/`. Copy anything lasting into your own docs before you delete it.

A leftover hook entry points to a script that no longer exists.

## Notes and project docs

`docs/satchel/` holds the agent's working notes. The installer doesn't create it; it appears the first time the agent saves something there. `AGENTS.md` ("Protect the context window") says what belongs there and what belongs in your project's own docs. When the plan makes a lasting decision, adds or removes a known limit, or changes how the system works, its last task copies the lasting decisions, known limits and how the system works into your docs, so you approve that step with the plan.

Commit `docs/satchel/` in a project you develop: git history keeps old plans. In a repo you only study, answer `y` when install offers to hide satchel, and the notes stay out of git.

## Loop: work while you are away

1. Describe the goal and say you'll be away. The agent writes `docs/satchel/plan.md` (tasks, each with its own check, and "Done when") and `.satchel/verify.sh` (your real tests and lint). Read both: they decide what "done" means.
2. Commit, then start it yourself:
   ```sh
   caffeinate -i sh .satchel/loop.sh                    # macOS: keeps the machine awake
   sh .satchel/loop.sh --tool codex --max 10 --minutes 20
   ```
3. When you're back, read its last lines and `docs/satchel/progress.md`, then review the branch.

Each round is a fresh session on one task, so the context stays small. The script, not the agent, runs `verify.sh`: a pass is committed, a failure goes to the next round with its output. When no task is open, a fresh session that didn't write the code reviews the branch and can add tasks.

| It stops when | Exit |
|---|---|
| Every task is closed, the checks pass and the review passes | 0 |
| It can't start: no plan, uncommitted changes, or checks that already fail | 1 |
| 3 rounds fail in a row, the agent changed a guard, `verify.sh` or "Done when", or a secret would be committed | 2 |
| Every remaining task needs your answer (`- [!]`, see "Questions" in the plan) | 3 |
| It reaches `--max` rounds (default 20), you `touch .satchel/STOP`, or you press Ctrl-C | 4 |

It works on its own `satchel/loop-*` branch and never pushes. A round is stopped after `--minutes` (default 30). There is no spending limit beyond those two, so start with a small `--max`.

**While you are there,** a Stop hook runs `verify.sh` whenever Claude Code or Codex ends a turn with changed code, and sends a failure back twice before letting go. It does nothing until `verify.sh` exists.

## Use it, tool by tool

Every tool gets the same 15 roles and 26 skills: the 11 method skills plus one generated skill per role. A role can run in two ways: as a **subagent** (separate context, tool limits enforced where the tool supports it) or **inline** as a skill (the current session acts as that role).

### Claude Code

```sh
cd <repo> && claude                       # trust the folder when asked; the project hook then applies
claude --agent orchestrator               # whole session as the orchestrator
claude -p "/repo-explainer explain this repo"   # one-shot, no UI
```
- **Roles:** `/agents` lists them. Say *"use the security subagent on src/auth"*, or `/security` to run it inline.
- **Skills:** type `/` to see them (e.g. `/diagram-svg`). Claude also loads them by itself when the description matches.
- **Rules:** `CLAUDE.md` contains `@AGENTS.md`, so both files load.
- **Hooks:** `/hooks` shows `PreToolUse → block-destructive.sh` and `Stop → loop.sh gate`.
- **Permissions:** for fewer prompts, run `/permissions` and allow read-only tools (`Read`, `Grep`, `Glob`, `Bash(git log:*)`, `Bash(git diff:*)`). Don't allow `Bash(*)`.

### Codex CLI

```sh
cd <repo> && codex exec --trust "hi"      # once: trusts the folder (writes ~/.codex/config.toml); or accept the trust prompt on first `codex`
codex                                     # then: /hooks → approve "satchel guard" (re-approve after changes)
codex exec '$repo-explainer explain this repo'   # one-shot; single quotes keep the shell off "$"
```
- **Roles:** use the skills, e.g. `$orchestrator <goal>` or `$security review src/auth`. `/skills` lists them. Codex 0.179 does not start the generated `.codex/agents/*.toml` subagents (its spawn tool takes no agent type), so roles run inline.
- **Rules:** reads `AGENTS.md` natively.
- **Limits:** read-only roles are prompt-only here. Codex's sandbox (`codex -s read-only`) applies to the whole session, so use it for review-only sessions.
- Project `.codex/` files and `.agents/skills` load only in a trusted project.

### OpenCode

```sh
cd <repo> && opencode                     # Tab cycles primary agents; pick "orchestrator"
opencode run --agent orchestrator "explain this repo and draw diagrams"   # one-shot
opencode run --agent security "review src/auth"
```
- **Roles:** `@security …` calls a subagent from any chat. Edit limits are enforced by each agent's `permissions`: read-only roles can't edit; repo-explainer and diagrammer can edit only `docs/satchel/**`. `opencode debug agents` shows what loaded.
- **Skills:** loaded natively from `.agents/skills`. Ask *"use the explain-repo skill"* or let it choose.
- **Permissions:** nothing to grant. `--auto` approves anything not explicitly denied; denials still hold.
- **Limits:** no satchel hook (OpenCode has no blocking hook we could verify), so rule 7 is prompt-only here.

### Antigravity (`agy`)

```sh
cd <repo> && agy                          # roles, skills and rules load natively from .agents/ and AGENTS.md
agy --agent orchestrator                  # whole session as the orchestrator
agy --mode plan                           # plan mode, a safe start for review work
agy -p "/repo-explainer explain this repo"    # one-shot
```
- **Roles:** `/security` runs one inline; the main agent can also delegate to the subagents in `.agents/agents`.
- **Hook:** `/hooks` should list `satchel-guard`. It runs in `--json` mode, because a non-zero exit fails open in Antigravity.
- After you edit skills, run `/skills reload`.
- `--dangerously-skip-permissions` skips approval prompts, but the hook still runs.

### Copilot CLI (untested: not installed here; based on GitHub's docs)

```sh
cd <repo> && copilot                      # approve the repo's agents and hooks when asked
copilot --agent orchestrator              # start as the orchestrator
```
- **Roles:** `/agent` picks one. Generated in `.github/agents/*.agent.md`, with tools limited by access level.
- **Skills:** loaded from `.agents/skills`. Rules come from `AGENTS.md`.
- **Hook:** `.github/hooks/satchel.json` (exit 2 blocks).

## Roles, skills and flows

The full tables are in `AGENTS.md`. In short:
- **Roles:** orchestrator, repo-explainer, diagrammer, developer, qa, security, software-architect, solution-architect, product-manager, designer, sre, cloud-infra, content-validator, challenger, reviewer.
- **Access:**
  - `read-only`: never edits.
  - `docs`: writes only `docs/satchel/`.
  - `code`: can edit code (qa: tests only).
  - `lead`: delegates, and writes plans and saved reports only in `docs/satchel/`.
- **Method skills:** plan-first, minimal-change, ask-dont-guess, evidence-report, verify-done, review-diff, explain-repo, diagram-svg (data visibly moves along the arrows), system-design, threat-model, work-loop.
- **Flows:** Explain, Review a project, New feature, Fix a bug, Change code, Infra or design review. The orchestrator asks for approval once, and every flow ends with the challenger.

## Harness engineering in satchel

Harness engineering means designing the environment the agent works in (instructions, tools, checks and feedback loops) so it does the right thing reliably, instead of hoping a better prompt will do it. When the agent fails, ask what capability or constraint was missing, and make it visible and enforced in the repo. ([OpenAI, "Harness engineering", 2026-02-11](https://openai.com/index/harness-engineering/))

| Principle | Where satchel does it |
|---|---|
| `AGENTS.md` is a map, not a manual | Under 100 lines (enforced by `check.sh`). Detail lives in skills, loaded only when needed (progressive disclosure). |
| What the agent can't see doesn't exist | "This repo" section with verified commands. Reports and diagrams are written to `docs/satchel/` in the repo, not left in chat. |
| Enforce rules mechanically, not only in prose | The hook blocks destructive commands, secrets and `.env` writes. Tool lists and OpenCode permissions enforce access levels. `check_diagram.py` validates diagrams. `check.sh` checks sizes, frontmatter, the registry and sync freshness. |
| Errors tell the agent how to fix them | Every `check.sh` failure ends with `fix: …`. The hook's message says not to retry and to hand the action to the user. |
| Feedback loop: fix the harness, not the output | Rule 9. A repeated mistake becomes a fact in `AGENTS.md`, a skill step, a check or a hook rule, proposed for your approval. |
| Agents verify and review agents | `verify-done` runs the real tests. content-validator fact-checks outputs. reviewer and challenger gate every flow. |
| Loop until verified, within limits | `loop.sh` and the Stop hook repeat work until `verify.sh` passes, with limits on rounds, time and repeated failures. The checks are sealed while the loop runs. |
| Memory outside the context window | `plan.md` and `progress.md` let a fresh session continue. Reads are narrow and wide searches go to subagents (see "Protect the context window" in `AGENTS.md`). |
| Fight drift | Single source plus generated adapters. `check.sh` fails when a role isn't in `AGENTS.md` or adapters are older than their source. |

## What it installs

```
AGENTS.md                         "This repo" (yours) + satchel block (rules, role and skill tables)
.agents/agents/<role>.md          15 roles: name, description, access
.agents/skills/<name>/SKILL.md    11 method skills (diagram-svg ships a template and a checker)
.satchel/                         sync.sh, check.sh, loop.sh, block-destructive.sh, manifest
docs/satchel/                     working notes; not installed, the agent creates it later
```
Generated by `sync.sh`. Never edit these by hand; edit `.agents/` and re-run `sh .satchel/sync.sh`.
- **All tools:** `.agents/skills/<role>/SKILL.md`, one thin skill per role.
- **Claude Code:** `CLAUDE.md` (`@AGENTS.md`), `.claude/skills/*` symlinks, `.claude/agents/*.md` (with `tools:`), `.claude/settings.json` (hooks).
- **Copilot CLI:** `.github/agents/*.agent.md`, `.github/hooks/satchel.json`.
- **Codex:** `.codex/agents/*.toml`, `.codex/hooks.json`.
- **OpenCode:** `.opencode/agents/*.md` (with `permissions`).
- **Antigravity:** `.agents/hooks.json`.

## Support matrix

Formats are taken from each tool's official docs, read 2026-12-24:
- **Claude Code:** [docs](https://code.claude.com/docs)
- **Codex:** [subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents.md), [hooks](https://learn.chatgpt.com/docs/hooks.md), [skills](https://learn.chatgpt.com/docs/build-skills.md)
- **OpenCode:** [agents](https://opencode.ai/docs/agents.md), [skills](https://opencode.ai/docs/skills.md)
- **Antigravity:** [subagents](https://antigravity.google/docs/subagents.md), [hooks](https://antigravity.google/docs/hooks.md)
- **Copilot:** [custom agents](https://docs.github.com/en/copilot/reference/custom-agents-configuration), [hooks](https://docs.github.com/en/copilot/reference/hooks-configuration)

| Tool (version tested) | Roles as subagents | Edit limits enforced by | Hook | Tested on macOS, 2026-12-24/25 |
|---|---|---|---|---|
| Claude Code 2.1.352 | yes | `tools:` list (no Write/Edit) | yes, exit 2 | 15 agents and 25 skills seen; hook blocked a force-push; merged `AGENTS.md` read |
| Codex CLI 0.179.0 | no (TOML generated, not used) | prompt only | generated, **untested** | skills seen once trusted |
| OpenCode 2.5.1 | yes | `permissions` | none | 15 agents load; docs-only edit allowed in `docs/satchel/` and denied elsewhere |
| Antigravity 1.6.1 | yes (native) | prompt only | yes, `--json` | 15 agents and 25 skills seen; hook blocked a force-push; merged `AGENTS.md` read |
| Copilot CLI | per docs | `tools:` list | per docs | **untested** |

## Change the kit

- **Add a role:** create `.agents/agents/<name>.md` (≤40 lines; frontmatter `name`, `description`, `access`; sections Scope, Method, Output, Rules) and add a row to the roles table in `AGENTS.md`.
- **Add a skill:** create `.agents/skills/<name>/SKILL.md` (≤60 lines; sections When to use, Process, Red flags, Verification) and add a row to the skills table.
- **Check it:** run `sh check.sh` in the kit, then `sh install.sh <repo>` to roll it out. The caps of 15 roles, 11 skills, 1 hook and 4 scripts keep the kit lean: replace something before adding.

## Known limits

- The hook greps the raw tool-call text. It is a guardrail, not a security boundary: a determined command gets past it, and it does not block reading `.env`.
- The loop's own limits are the round count, the time per round and its guards, not a sandbox. The agent runs with your user's rights, using each tool's automatic approval mode; for untrusted code, run it in a container.
- The loop was run end to end with Claude Code only. Codex, OpenCode and Antigravity use the flags from their own `--help`, untested. OpenCode has no hook, so nothing there blocks a push.
- An agent can still weaken a test inside the loop. The review session looks for that, and so should you.
- The hook does not block `rm -rf` of an ordinary folder, SQL such as `DROP DATABASE`, `git push --delete` (even of `main`), a push after `git -C` with a quoted path that contains spaces, or a force-push to any branch other than `main`, `master` or `production`.
- The rules for root or home deletion, protected branches, `.env` writes and secrets match the whole tool call, so quoted text or a written file that only mentions such a command is blocked too.
- The rules for recursive `rm` on `*` or `./*` (`-r`, `-R`, `--recursive`; `rm -f *` is allowed), download-to-shell and AWS credentials look only at command words outside quotes and before any heredoc. These get past them: `sh -c "..."`, anything after `<<`, `bash <(curl ...)`, a command after `do`, `time` or `VAR=value`, a pipe into another interpreter, and reading the file from a script or a file-read tool.
- `docs` roles and the `lead` are limited to `docs/satchel/` only in OpenCode. In the other tools they can write anywhere.
- In a target repo, `check.sh` does not check skills or roles you added yourself, or ones you edited and kept on a re-run. It still scans your `README.md`, `AGENTS.md` and `.agents/` for secrets.
- Without git, the Codex and Antigravity hooks work only when the tool is started in the install folder.
- A repo installed before the Stop hook keeps its old hook files and gets a note with the entry to add.
- A repo installed before the hook-path fixes keeps its old hook commands: delete `.codex/hooks.json` and `.agents/hooks.json`, then re-run `install.sh`. If you added your own hooks to those files, edit the satchel command instead. Its old `.satchel/manifest` may also list files you kept, so check it before uninstalling.
- Read-only roles keep shell access (for `git log`, `grep`) and could still write through it. Tool lists and permissions remove the edit tools only; the rest relies on the prompt.
- Diagram layout is written by the model. The checker catches overlaps, missing steps and external references, not ugliness, so look at the result.
- Credits: see `CREDITS.md`.
