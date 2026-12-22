#!/bin/sh
# satchel check: validate the kit. Usage: sh check.sh   Exit 0 = all good.
set -u

D=$(cd "$(dirname "$0")" && pwd)
case $D in
  */.satchel) ROOT=${D%/.satchel}; KIT=0; HOOKS=.satchel ;;
  *)          ROOT=$D;             KIT=1; HOOKS=hooks ;;
esac
cd "$ROOT" || exit 1
fails=0
fail() { echo "FAIL: $1"; fails=$((fails + 1)); }
lines() { wc -l < "$1" | tr -d ' '; }
# Skills must stay short in the kit (60); in a target repo only the spec's 500 applies.
if [ "$KIT" = 1 ]; then SKILL_MAX=60; else SKILL_MAX=500; fi

[ -f AGENTS.md ] || fail "AGENTS.md missing"
[ -f AGENTS.md ] && [ "$(lines AGENTS.md)" -ge 100 ] && fail "AGENTS.md has $(lines AGENTS.md) lines (limit: under 100)"

# frontmatter: first line '---', a name: (equal to its name), a description: of 1-1024 chars
fm() { # file expected-name
  [ "$(head -n 1 "$1")" = "---" ] || { fail "$1: no frontmatter"; return; }
  n=$(sed -n '2,/^---$/s/^name: *//p' "$1" | head -n 1)
  d=$(sed -n '2,/^---$/s/^description: *//p' "$1" | head -n 1)
  [ "$n" = "$2" ] || fail "$1: name '$n' should be '$2'"
  [ -n "$d" ] && [ "${#d}" -le 1024 ] || fail "$1: description missing or over 1024 chars"
}

for s in .agents/skills/*/SKILL.md; do
  [ -f "$s" ] || { fail "no skills found"; break; }
  fm "$s" "$(basename "$(dirname "$s")")"
  [ "$(lines "$s")" -ge "$SKILL_MAX" ] && fail "$s has $(lines "$s") lines (limit: under $SKILL_MAX)"
  for h in "When to use" "Process" "Red flags" "Verification"; do
    grep -qi "$h" "$s" || fail "$s: missing section '$h'"
  done
done
for a in .agents/agents/*.md; do [ -f "$a" ] && fm "$a" "$(basename "$a" .md)"; done

h=$HOOKS/block-destructive.sh
[ -f "$h" ] || fail "$h missing"
[ -f "$h" ] && [ "$(lines "$h")" -ge 40 ] && fail "$h has $(lines "$h") lines (limit: under 40)"

if [ "$KIT" = 1 ]; then # v1 hard limits apply to the kit itself, not to a target repo
  c() { ls -d $1 2>/dev/null | wc -l | tr -d ' '; }
  [ "$(c '.agents/skills/*/')" -le 6 ] || fail "more than 6 skills"
  [ "$(c '.agents/agents/*.md')" -le 2 ] || fail "more than 2 subagents"
  [ "$(c 'hooks/*')" -le 1 ] || fail "more than 1 hook"
  [ "$(c '*.sh')" -le 3 ] || fail "more than 3 root scripts"
fi

# simple secret scan (patterns only; not a substitute for a real scanner)
pat='AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|sk-[A-Za-z0-9]{20,}|xox[abp]-[A-Za-z0-9-]{10,}|(api[_-]?key|secret|password|token)[A-Za-z_]* *[=:] *["'"'"'][^"'"'"']{8,}'
hits=$(grep -rEIl --exclude=check.sh --exclude-dir=.git -e "$pat" AGENTS.md README.md CREDITS.md .agents "$HOOKS" ./*.sh 2>/dev/null)
[ -z "$hits" ] || fail "possible secret in: $hits"

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "$HOOKS"/*.sh ./*.sh >/dev/null 2>&1 || shellcheck "$HOOKS"/*.sh ./*.sh || fail "shellcheck reported issues"
else
  echo "note: shellcheck not installed; skipped"
fi

[ "$fails" -eq 0 ] && echo "check: OK" || echo "check: $fails failure(s)"
[ "$fails" -eq 0 ]
