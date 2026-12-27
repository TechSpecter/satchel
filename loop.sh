#!/bin/sh
# satchel loop: work through docs/satchel/plan.md while you are away.
# Usage: sh .satchel/loop.sh [--tool claude|codex|opencode|agy] [--max N] [--minutes N]
#        sh .satchel/loop.sh gate      (Stop hook for Claude Code and Codex, not for people)
# Each round starts a fresh agent session on one open task, then this script, not the agent, runs
# .satchel/verify.sh. Pass: commit. Fail: the next session gets the output. When no task is open, a
# fresh session reviews the whole branch and may add tasks. Starting the loop approves the plan.
# It works on its own branch, never pushes, and stops on: done, a question for you, 3 failures in a
# row, --max rounds (default 20), a changed guard file, or a file named .satchel/STOP.
# Exit: 0 done, 1 could not start, 2 stopped on a problem, 3 needs your answer, 4 limit or STOP.
set -u

D=$(cd "$(dirname "$0")" && pwd)
case $D in */.satchel) ROOT=${D%/.satchel} ;; *) ROOT=$D ;; esac
cd "$ROOT" || exit 1
PLAN=docs/satchel/plan.md; REVIEW=docs/satchel/review.md; V=.satchel/verify.sh; L=.satchel/loop

logs() { mkdir -p "$L"; [ -e "$L/.gitignore" ] || echo '*' > "$L/.gitignore"; }
limit=
verify() { $limit sh "$V" > "$L/verify.log" 2>&1 </dev/null; }
limited() { # command; killed with its children after $minutes, exit 124
  perl -e 'my $s = shift; my $p = fork; if (!$p) { setpgrp; exec @ARGV; exit 127 }
    $SIG{INT} = $SIG{TERM} = sub { kill "KILL", -$p; exit 130 };
    $SIG{ALRM} = sub { kill "TERM", -$p; sleep 5; kill "KILL", -$p; exit 124 };
    alarm $s; waitpid $p, 0; exit($? >> 8 || ($? ? 1 : 0))' "$((minutes * 60))" "$@"
}
code_changes() { git status --porcelain -- . ':!docs/satchel' 2>/dev/null; }

gate() { # exit 2 sends the agent back to work; at most 3 times for one problem
  [ -f "$V" ] && [ -z "${SATCHEL_LOOP:-}" ] && [ -n "$(code_changes)" ] || exit 0
  logs
  now=$({ git rev-parse HEAD; git diff HEAD; git ls-files -o --exclude-standard | git hash-object --stdin-paths; } 2>/dev/null | git hash-object --stdin)
  [ "$now" != "$(cat "$L/gate-seen" 2>/dev/null)" ] || exit 0
  if verify; then echo "$now" > "$L/gate-seen"; rm -f "$L/gate-fails"; exit 0; fi
  fails=$(($(cat "$L/gate-fails" 2>/dev/null || echo 0) + 1)); echo "$fails" > "$L/gate-fails"
  if [ "$fails" -ge 3 ]; then
    echo "$now" > "$L/gate-seen"; rm -f "$L/gate-fails"
    echo '{"systemMessage":"satchel: .satchel/verify.sh still fails after 3 tries. See .satchel/loop/verify.log"}'; exit 0
  fi
  { echo "satchel: not done, $V fails. Fix the cause (never weaken a test) or, if the failure is not from your change, say so. Last lines:"; tail -n 30 "$L/verify.log"; } >&2
  exit 2
}

die() { echo "loop: $1" >&2; exit 1; }
count() { grep -c "^- \[$1\]" "$PLAN" 2>/dev/null || true; }
# What an unattended agent must not change: the guards, the checks and the definition of done.
seal() {
  { cat .satchel/*.sh .claude/settings.json .claude/settings.local.json .codex/hooks.json .agents/hooks.json .github/hooks/satchel.json 2>/dev/null
    awk '/^## /{ p = /^## Done when/ } p' "$PLAN"; } | git hash-object --stdin
}
finish() { # exit-code message
  echo "loop: $2"
  echo "loop: $(count x) done, $(count ' ') open, $(count '!') blocked, $n round(s), branch $(git rev-parse --abbrev-ref HEAD). Logs: $L/"
  [ -z "$(git status --porcelain)" ] || echo "loop: uncommitted work is left in place for you to inspect (git status)"
  printf '\a'; exit "$1"
}
agent() { # prompt; one fresh session
  case $tool in
    claude)   set -- claude -p "$1" --permission-mode auto ;;
    codex)    set -- codex exec --sandbox workspace-write "$1" ;;
    opencode) set -- opencode run --auto "$1" ;;
    agy)      set -- agy --mode auto -p "$1" ;;
  esac
  (export SATCHEL_LOOP=1; limited "$@") </dev/null > "$L/$n-$kind.log" 2>&1
}
commit() { # message; refuses secrets
  git add -A . || return 1
  bad_files=$(git diff --cached --name-only --diff-filter=d | grep -E '(^|/)(\.env(\.(local|production|prod|development|dev|staging))?|id_(rsa|ed25519|ecdsa)|[^/]*\.(pem|key))$')
  if [ -n "$bad_files" ] || git diff --cached | grep -Eq '^\+.*(AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|(^|[^A-Za-z0-9])sk-[A-Za-z0-9_-]{20,}|xox[abp]-[A-Za-z0-9-]{10,})'; then
    git reset -q; finish 2 "stopped: a secret or key file would have been committed ${bad_files:-(see git diff)}"
  fi
  git diff --cached --quiet || git commit -qm "$1" > "$L/commit.log" 2>&1 </dev/null
}

main() {
  tool=claude; max=20; minutes=30; limit=limited
  while [ $# -gt 0 ]; do
    case $1 in
      --tool) tool=${2:-} ;; --max) max=${2:-} ;; --minutes) minutes=${2:-} ;;
      *) die "unknown option '$1' (known: --tool, --max, --minutes)" ;;
    esac
    shift; [ $# -gt 0 ] && shift
  done
  case $tool in claude|codex|opencode|agy) ;; *) die "--tool must be claude, codex, opencode or agy" ;; esac
  for v in "$max" "$minutes"; do case $v in ''|*[!0-9]*|0) die "--max and --minutes need a whole number above 0" ;; esac; done
  [ -z "${SATCHEL_LOOP:-}" ] || die "already inside a loop"
  for c in "$tool" perl; do command -v "$c" >/dev/null 2>&1 || die "$c is not installed"; done
  git rev-parse -q --verify HEAD >/dev/null 2>&1 || die "needs a git repo with at least one commit"
  [ -f "$PLAN" ] || die "no $PLAN. Ask your agent: \"use the work-loop skill to write the plan\""
  [ -f "$V" ] || die "no $V. It must run your real tests and lint; ask your agent to propose it (work-loop skill)"
  grep -q '^## Done when' "$PLAN" || die "$PLAN has no '## Done when' section"
  [ "$(count ' ')" -gt 0 ] || die "$PLAN has no open task ('- [ ] ...')"
  [ -z "$(git status --porcelain)" ] || die "uncommitted changes. Commit or stash them first, so each round can be undone"
  rm -f .satchel/STOP; logs
  verify || die "$V already fails. Fix that first; see $L/verify.log"
  [ -z "$(git status --porcelain)" ] || die "$V leaves files behind (git status). Add them to .gitignore first"
  case $(git rev-parse --abbrev-ref HEAD) in satchel/*) ;; *) git switch -qc "satchel/loop-$(date +%Y%m%d%H%M%S)" || die "could not create a branch" ;; esac
  base=$(git merge-base HEAD "$(git config init.defaultBranch || echo main)" 2>/dev/null || git rev-parse HEAD)
  sealed=$(seal); n=0; fails=0; note=
  trap 'finish 4 "interrupted"' INT TERM
  echo "loop: $(count ' ') open task(s) with $tool, at most $max rounds of $minutes min. Stop: touch .satchel/STOP"

  while :; do
    [ ! -e .satchel/STOP ] || finish 4 "stopped: .satchel/STOP exists"
    [ "$n" -lt "$max" ] || finish 4 "stopped: reached $max rounds"
    [ "$fails" -lt 3 ] || finish 2 "stopped: 3 failed rounds in a row. Last problem:$note"
    if [ "$(count ' ')" -gt 0 ]; then kind=work
    elif [ "$(count '!')" -gt 0 ]; then finish 3 "needs you: answer the '- [!]' tasks in $PLAN, set them to '- [ ]', commit and re-run"
    else kind=review; fi
    n=$((n + 1)); closed=$(($(count x) + $(count '!')))
    [ "$kind" = work ] || rm -f "$REVIEW"
    echo "loop: round $n ($kind) $(date +%H:%M)"
    agent "You are in an unattended satchel loop, round $n. Nobody can answer questions. Read .agents/skills/work-loop/SKILL.md and follow its '$kind session' steps exactly, once, then end. The branch started at commit $base.${note:+ The previous round failed:$note}"
    code=$?; note=
    [ "$(seal)" = "$sealed" ] || finish 2 "stopped: the session changed a guard, $V or 'Done when' (git diff shows it)"
    if [ "$code" -ne 0 ]; then note=" the agent ended with exit $code (124 = out of time), see $L/$n-$kind.log."
    elif ! verify; then note=" $V fails, see $L/verify.log. Fix the cause first."
    elif [ "$kind" = work ]; then
      [ $(($(count x) + $(count '!'))) -gt "$closed" ] || note=" no task was closed in $PLAN."
    elif [ -n "$(code_changes)" ]; then finish 2 "stopped: the review session changed code"
    elif ! grep -qx 'Verdict: pass' "$REVIEW" 2>/dev/null && [ "$(count ' ')" -eq 0 ]; then
      note=" the review gave neither 'Verdict: pass' in $REVIEW nor a new task."
    fi
    if [ -z "$note" ]; then
      commit "loop: round $n ($kind), $(count x) done, $(count ' ') open" || note=" git commit failed, see $L/commit.log."
    fi
    if [ -n "$note" ]; then fails=$((fails + 1)); echo "loop: round $n failed:$note"; continue; fi
    fails=0
    [ "$kind" = review ] && [ $(($(count ' ') + $(count '!'))) -eq 0 ] && finish 0 "done: every task is closed, $V passes and the review passed"
  done
}

case ${1:-} in gate) gate ;; *) main "$@" ;; esac
exit
