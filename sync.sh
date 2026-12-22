#!/bin/sh
# satchel sync: generate tool adapters from the core. Never hand-edit the output.
# Usage: sh sync.sh [claude|copilot|all]   (default: all; anything else fails)
# Prints one "GENERATED <path>" line per file it writes. Exit 1 if any step needs you.
set -u

D=$(cd "$(dirname "$0")" && pwd)
case $D in
  */.satchel) ROOT=${D%/.satchel}; HOOK=.satchel/block-destructive.sh ;;
  *)          ROOT=$D;             HOOK=hooks/block-destructive.sh ;;
esac
cd "$ROOT" || exit 1
status=0
warn() { echo "NEEDS ACTION: $1" >&2; status=1; }

sync_claude() {
  # Claude Code ignores AGENTS.md when CLAUDE.md exists, so import it.
  if [ ! -e CLAUDE.md ]; then
    printf '@AGENTS.md\n' > CLAUDE.md; echo "GENERATED CLAUDE.md"
  elif ! grep -q '^@AGENTS.md' CLAUDE.md; then
    warn "CLAUDE.md exists without '@AGENTS.md'. Add that line to it."
  fi
  # Claude Code reads skills only from .claude/skills.
  # Docs confirm a skill entry may be a symlink to a directory, so link each skill.
  mkdir -p .claude/skills
  for s in .agents/skills/*/; do
    [ -d "$s" ] || { warn "no skills in .agents/skills"; break; }
    n=$(basename "$s")
    if [ -L ".claude/skills/$n" ]; then :
    elif [ -e ".claude/skills/$n" ]; then
      warn ".claude/skills/$n exists and is not a symlink. Remove it, then re-run."
    else
      ln -s "../../.agents/skills/$n" ".claude/skills/$n"; echo "GENERATED .claude/skills/$n"
    fi
  done
  # Subagents: same file plus a read-only tools line (Bash is prompt-limited to read-only git).
  mkdir -p .claude/agents
  for f in .agents/agents/*.md; do
    [ -e "$f" ] || { warn "no subagents in .agents/agents"; break; }
    awk '{print} /^description:/{print "tools: Read, Grep, Glob, Bash"}' "$f" > ".claude/agents/$(basename "$f")"
    echo "GENERATED .claude/agents/$(basename "$f")"
  done
  # Hook entry. Only written if no settings file exists: merging JSON without jq is fragile.
  snippet="{\"hooks\":{\"PreToolUse\":[{\"matcher\":\"Bash|Write|Edit|MultiEdit\",\"hooks\":[{\"type\":\"command\",\"command\":\"sh \\\"\$CLAUDE_PROJECT_DIR/$HOOK\\\"\"}]}]}}"
  if [ ! -e .claude/settings.json ]; then
    printf '%s\n' "$snippet" > .claude/settings.json; echo "GENERATED .claude/settings.json"
  elif ! grep -q block-destructive .claude/settings.json; then
    warn ".claude/settings.json exists. Merge this hook entry by hand: $snippet"
  fi
}

sync_copilot() {
  mkdir -p .github/hooks
  printf '{"version":1,"hooks":{"preToolUse":[{"type":"command","bash":"sh %s","timeoutSec":10}]}}\n' "$HOOK" \
    > .github/hooks/satchel.json
  echo "GENERATED .github/hooks/satchel.json"
}

case ${1:-all} in
  claude)  sync_claude ;;
  copilot) sync_copilot ;;
  all)     sync_claude; sync_copilot ;;
  *) echo "sync.sh: unknown tool '$1' (known: claude, copilot, all)" >&2; exit 1 ;;
esac
exit $status
