#!/bin/sh
# satchel install: copy the kit into a target repo (a clone, an existing project or a new one),
# then generate the adapters for Claude Code, Copilot, Codex, OpenCode and Antigravity.
# Usage: sh install.sh [--mode keep|replace|combine] [target-dir]    (no argument: asks for the path)
# A repo that already has agents, skills or rules is assessed first, and you choose:
#   keep     write nothing (the default when there is no answer)
#   replace  move yours to .satchel/backup-<time>/, then install everything
#   combine  keep yours, add only the skills you lack, and write a merge brief for the overlaps
# Idempotent. If a file exists and differs, asks (y/N on stdin) and backs it up first.
# AGENTS.md is merged, not replaced: satchel's rules live in a marked block.
# Anything it does is printed. Removal: delete the paths listed in <target>/.satchel/manifest.
set -u

SRC=$(cd "$(dirname "$0")" && pwd)
mode=
if [ "${1:-}" = "--mode" ]; then
  mode=${2:-}; shift; [ $# -gt 0 ] && shift
  case $mode in keep|replace|combine) ;; *) echo "usage: --mode keep|replace|combine" >&2; exit 1 ;; esac
fi
target=${1:-}
if [ -z "$target" ]; then
  printf 'Path of the repo to install satchel into (cloned, existing or new): '
  read -r target || target=
fi
# shellcheck disable=SC2088 # matches a literal ~ typed at the prompt, then expands it by hand
case $target in "~"|"~/"*) target=$HOME${target#\~} ;; esac
[ -n "$target" ] || { echo "usage: sh install.sh [target-dir]" >&2; exit 1; }
if [ ! -d "$target" ]; then
  printf '%s does not exist. Create it? [y/N] ' "$target"
  read -r ans || ans=n
  [ "$ans" = y ] || { echo "nothing installed" >&2; exit 1; }
  mkdir -p "$target" && echo "created     $target"
fi
T=$(cd "$target" && pwd)
[ "$T" != "$SRC" ] || { echo "target is the kit itself" >&2; exit 1; }
[ -e "$T/.git" ] || echo "note: $T is not a git repo; the Codex and Antigravity hooks then work only when the tool is started in that folder"
stamp=$(date +%Y%m%d%H%M%S)
list=$(mktemp)
kept=$(mktemp)
rc=0

put() { # source-relative-path destination-relative-path
  dest=$T/$2
  mkdir -p "$(dirname "$dest")"
  if [ ! -e "$dest" ]; then
    cp "$SRC/$1" "$dest"; echo "installed   $2"; echo "$2" >> "$list"
  elif cmp -s "$SRC/$1" "$dest"; then
    echo "unchanged   $2"; echo "$2" >> "$list"
  else
    printf 'differs: %s. Back up to %s.bak.%s and overwrite? [y/N] ' "$2" "$2" "$stamp"
    read -r ans || ans=n
    if [ "$ans" = y ]; then
      cp "$dest" "$dest.bak.$stamp"; cp "$SRC/$1" "$dest"
      echo "overwrote   $2 (backup: $2.bak.$stamp)"; echo "$2" >> "$list"
    else
      echo "kept yours  $2"; echo "$2" >> "$kept"
    fi
  fi
}

# Assessment. Only a repo that has never had satchel is assessed; a re-run keeps its recorded mode.
AGENTDIRS='.claude/agents .claude/skills .claude/rules .agents/agents .agents/roles .agents/skills .agents/rules .codex/agents .opencode/agents .github/agents'
theirs() { # their agent files, one "dir/name" per line
  for d in $AGENTDIRS; do
    for e in "$T/$d"/*; do [ -e "$e" ] || [ -L "$e" ] || continue; echo "$d/${e##*/}"; done
  done
}
names() { # kind (agents|roles|skills|rules) -> unique names, without extensions
  theirs | grep "/$1/" | sed 's|.*/||; s|\.agent\.md$||; s|\.md$||; s|\.toml$||' | sort -u | tr '\n' ' '
}
kit() { for e in "$SRC/.agents/$1"/*; do n=${e##*/}; echo "${n%.md}"; done; }
assess() {
  have=" $(names agents)$(names roles)$(names skills)"
  same=; new_skills=; new_roles=
  for n in $(kit skills); do case $have in *" $n "*) same="$same $n" ;; *) new_skills="$new_skills $n" ;; esac; done
  for n in $(kit agents); do case $have in *" $n "*) same="$same $n" ;; *) new_roles="$new_roles $n" ;; esac; done
  guard=no; grep -q PreToolUse "$T/.claude/settings.json" 2>/dev/null && guard=yes
  echo "This repo already has an agent setup. Nothing has been written yet."
  # shellcheck disable=SC2046 # one name per line
  echo "  your agents and roles:  $(printf '%s\n' $(names agents) $(names roles) | sort -u | tr '\n' ' ')"
  echo "  your skills:            $(names skills)"
  echo "  your rule files:        $(names rules)"
  echo "  your AGENTS.md:         $([ -f "$T/AGENTS.md" ] && echo "$(wc -l < "$T/AGENTS.md" | tr -d ' ') lines" || echo none)"
  echo "  your PreToolUse hook in .claude/settings.json: $guard"
  echo "  same name in both:      ${same:- none}"
  echo "  skills you lack:        ${new_skills:- none}"
  echo "  roles you lack:         ${new_roles:- none}"
  # shellcheck disable=SC2086 # one name per line
  if [ "$(printf '%s\n' $have | sed '/^$/d' | sort -u | wc -l)" -le 1 ]; then
    echo "Recommended: 2 (replace). Your setup is one item or less, so there is little to merge."
  else
    echo "Recommended: 3 (combine). You have a working setup; replacing it would lose rules written for this repo, and keeping only it misses the skills listed above."
  fi
}
SKIP=
if [ -f "$T/.satchel/mode" ]; then
  mode=$(cat "$T/.satchel/mode")
elif [ -f "$T/.satchel/manifest" ]; then
  mode=full
elif [ -n "$(theirs)" ]; then
  assess
  if [ -z "$mode" ]; then
    printf 'Choose: 1) keep yours, write nothing  2) replace with satchel (yours is backed up)  3) combine  [1] '
    read -r ans || ans=1
    case $ans in
      2) printf 'Type replace to move your agents, skills and rules into a backup folder: '
         read -r ans || ans=; [ "$ans" = replace ] && mode=replace || mode=keep ;;
      3) mode=combine
         printf 'Skills to leave out, separated by spaces (Enter for none): '
         read -r SKIP || SKIP= ;;
      *) mode=keep ;;
    esac
  fi
  [ "$mode" != keep ] || { echo "kept yours: nothing was written"; rm -f "$list" "$kept"; exit 0; }
  if [ "$mode" = replace ]; then
    # shellcheck disable=SC2086 # one path per word
    if [ -n "$(git -C "$T" status --porcelain -- $AGENTDIRS 2>/dev/null)" ]; then
      echo "NEEDS ACTION: commit or stash your changes to the agent files first; nothing was written" >&2; exit 1
    fi
    for d in $AGENTDIRS; do
      [ -d "$T/$d" ] || continue
      mkdir -p "$T/.satchel/backup-$stamp/${d%/*}"
      mv "$T/$d" "$T/.satchel/backup-$stamp/$d"; echo "backed up   $d -> .satchel/backup-$stamp/$d"
    done
    echo "note: tests that check your old agent files will now fail; the backup has the originals"
    replaced=1
  fi
else
  [ "$mode" != keep ] || { echo "kept yours: nothing was written"; rm -f "$list" "$kept"; exit 0; }
  mode=full
fi
[ "$mode" != replace ] || mode=full

# AGENTS.md: satchel owns only the marked block; text outside it (e.g. "## This repo") is yours.
BEGIN='<!-- satchel:begin (managed by satchel install.sh; edit outside this block) -->'
blk=$(mktemp)
use() { grep "^| \`$1\` |" "$SRC/AGENTS.md" | awk -F'|' '{ print $3 }'; }
wanted() { # the skills this install adds
  for n in $(kit skills); do
    case " $SKIP " in *" $n "*) continue ;; esac
    if [ "$mode" = combine ]; then
      if [ -f "$T/.satchel/skills" ]; then grep -qx "$n" "$T/.satchel/skills" || continue
      elif [ -e "$T/.agents/skills/$n" ] || [ -e "$T/.claude/skills/$n" ]; then continue; fi
    fi
    echo "$n"
  done
}
if [ "$mode" = combine ]; then
  add=$(wanted)
  # shellcheck disable=SC2016 # the backticks are literal Markdown table cells
  { echo "$BEGIN"; printf '## Extra skills (from satchel)\n\nThe rules above stay in charge. Read a skill before doing that kind of work.\n\n| Skill | File | Use it when |\n|---|---|---|\n'
    for n in $add; do printf '| `%s` | [`.agents/skills/%s/SKILL.md`](.agents/skills/%s/SKILL.md) |%s|\n' "$n" "$n" "$n" "$(use "$n")"; done
    echo '<!-- satchel:end -->'; } > "$blk"
else
  { echo "$BEGIN"; cat "$SRC/AGENTS.md"; echo '<!-- satchel:end -->'; } > "$blk"
fi
A=$T/AGENTS.md
if [ ! -e "$A" ] || cmp -s "$SRC/AGENTS.md" "$A"; then   # new, or an older satchel copy
  { printf '# AGENTS.md\n\n## This repo\n\nWhat it is: (fill in)\nRun: (fill in)  Test: (fill in)  Lint: (fill in)  Build: (fill in)\n'
    printf '<!-- Agents: fill these from verified repo files and propose the edit (satchel rule 9). -->\n\n'
    cat "$blk"; } > "$A"; echo "installed   AGENTS.md (fill in its 'This repo' section)"
elif grep -q '^<!-- satchel:begin' "$A" &&
  ! awk '/^<!-- satchel:begin/ { b++; bl = NR } /^<!-- satchel:end/ { e++; el = NR } END { exit !(b == 1 && e == 1 && el > bl) }' "$A"; then
  echo "NEEDS ACTION: AGENTS.md kept as is; it needs exactly one satchel:begin line followed by one satchel:end line. Fix the markers and re-run" >&2
  rc=1
elif grep -q '^<!-- satchel:begin' "$A"; then
  awk -v f="$blk" 'BEGIN { while ((getline l < f) > 0) b = b l "\n" }
    /^<!-- satchel:begin/ { printf "%s", b; skip = 1; next } /^<!-- satchel:end/ { skip = 0; next } !skip' "$A" > "$A.new"
  if cmp -s "$A" "$A.new"; then rm -f "$A.new"; echo "unchanged   AGENTS.md"; else
    cp "$A" "$A.bak.$stamp"; mv "$A.new" "$A"; echo "updated     AGENTS.md (satchel block, backup: AGENTS.md.bak.$stamp)"
  fi
else
  if [ "$mode" = combine ] || [ "${replaced:-0}" = 1 ]; then ans=y; else
    printf 'AGENTS.md exists. Append the satchel rules as a marked block (your text is kept)? [y/N] '
    read -r ans || ans=n
  fi
  if [ "$ans" = y ]; then
    cp "$A" "$A.bak.$stamp"; { printf '\n'; cat "$blk"; } >> "$A"; echo "appended    AGENTS.md (backup: AGENTS.md.bak.$stamp)"
  else
    echo "NEEDS ACTION: AGENTS.md kept as is; satchel rules are not loaded until you re-run and answer y" >&2
    rc=1
  fi
fi
rm -f "$blk"
if [ "$mode" = combine ]; then
  mkdir -p "$T/.satchel/adopt"
  # shellcheck disable=SC2086 # one skill name per line
  printf '%s\n' $add > "$T/.satchel/skills"; echo combine > "$T/.satchel/mode"
  printf '.satchel/skills\n.satchel/mode\n' >> "$list"
  for n in $add; do
    for f in $(cd "$SRC" && find ".agents/skills/$n" -type f ! -name '.DS_Store' | sort); do put "$f" "$f"; done
  done
  for f in AGENTS.md $(cd "$SRC" && find .agents -type f -name '*.md' | sort); do put "$f" ".satchel/adopt/kit/${f#.agents/}"; done
  cat > "$T/.satchel/adopt/MERGE.md" <<'EOF'
# Merge brief: combine satchel with this repo's setup

Your setup stays in charge. satchel's originals are in `kit/` (roles in `kit/agents/`, skills in `kit/skills/`, rules in `kit/AGENTS.md`).

1. Read this repo's AGENTS.md, its agents, roles, skills and rules, and the tests that check them.
2. For every satchel rule, role and skill, find what here does the same job, whatever it is called.
3. Report one row per item: yours, satchel's, the real difference, and keep yours / merge / add / skip, with the reason.
4. Wait for the owner's approval.
5. Apply it in this repo's own layout and naming: fold the useful lines into the existing files, and add only what has no home. Never weaken an existing limit or test.
6. Run this repo's own checks, then `sh .satchel/check.sh`, and report the real output.
EOF
  echo ".satchel/adopt/MERGE.md" >> "$list"
  echo "installed   .satchel/adopt/MERGE.md (ask your agent to follow it, to merge the overlaps)"
  S=$T/.claude/settings.json
  if [ -f "$S" ] && ! grep -q block-destructive "$S" && command -v python3 >/dev/null 2>&1; then
    printf 'Add the satchel command guard and test gate to your .claude/settings.json (a backup is made)? [y/N] '
    read -r ans || ans=n
    if [ "$ans" = y ]; then
      cp "$S" "$S.bak.$stamp"
      python3 -I - "$S" <<'EOF' && echo "updated     .claude/settings.json (added the guard and the gate)"
import json, sys
p = sys.argv[1]
d = json.load(open(p))
d.setdefault("hooks", {}).setdefault("PreToolUse", []).append({
    "matcher": "Bash|Write|Edit|MultiEdit",
    "hooks": [{"type": "command", "command": 'sh "$CLAUDE_PROJECT_DIR/.satchel/block-destructive.sh"'}]})
d["hooks"].setdefault("Stop", []).append({
    "hooks": [{"type": "command", "command": 'sh "$CLAUDE_PROJECT_DIR/.satchel/loop.sh" gate'}]})
with open(p, "w") as f:
    json.dump(d, f, indent=2)
    f.write("\n")
EOF
    fi
  fi
else
  for f in $(cd "$SRC" && find .agents -type f ! -name '.DS_Store' | sort); do put "$f" "$f"; done
fi
put sync.sh .satchel/sync.sh
put loop.sh .satchel/loop.sh
put check.sh .satchel/check.sh
put hooks/block-destructive.sh .satchel/block-destructive.sh

(cd "$T" && sh .satchel/sync.sh all) > "$list.gen"
sync_status=$?
cat "$list.gen"
sed -n 's/^GENERATED //p' "$list.gen" >> "$list"
# Earlier entries stay (a re-run only reports files it newly generated), except those that are now
# the user's: kept above, or an adapter or skill link that sync.sh leaves alone. Uninstall deletes the list.
earlier() {
  grep -vxF -f "$kept" "$T/.satchel/manifest" 2>/dev/null | while read -r p; do
    case $p in
      .claude/skills/*) [ -L "$T/$p" ] || [ ! -e "$T/$p" ] || continue ;;
      .claude/agents/*|.codex/agents/*|.github/agents/*|.opencode/agents/*)
        [ ! -e "$T/$p" ] || grep -q "GENERATED by satchel" "$T/$p" || continue ;;
    esac
    echo "$p"
  done
}
# Never listed, even if an earlier install did: the user adds to these, and uninstall must not take that.
shared='CLAUDE\.md|\.claude/settings\.json|\.codex/hooks\.json|\.agents/hooks\.json|\.github/hooks/satchel\.json'
{ echo ".satchel/manifest"; cat "$list"; earlier; } | grep -vxE "$shared" | sort -u > "$list.new"
cp "$list.new" "$T/.satchel/manifest"
rm -f "$list" "$list.gen" "$list.new" "$kept"
echo "manifest    .satchel/manifest ($(wc -l < "$T/.satchel/manifest" | tr -d ' ') paths; AGENTS.md, CLAUDE.md, .gitignore and the hook config files are not listed, see README 'Remove')"
# A new project has no .gitignore yet, and an agent may run "git add -A". Yours from here on, so not listed.
if [ "$mode" = full ] && [ ! -e "$T/.gitignore" ] && ! git -C "$T" rev-parse -q --verify HEAD >/dev/null 2>&1; then
  printf '%s\n' .env '.env.*' '!.env.example' '*.pem' '*.key' .DS_Store '*.bak.*' > "$T/.gitignore"
  echo "installed   .gitignore (secrets and backups; add your stack's build folders)"
fi
# Optional: keep satchel out of git status in a repo you only study (local to this clone, not committed).
ex=$(git -C "$T" rev-parse --git-path info/exclude 2>/dev/null) && case $ex in /*) ;; *) ex=$T/$ex ;; esac
if [ "$mode" = full ] && [ "${replaced:-0}" != 1 ] && [ -n "${ex:-}" ] && ! grep -q '^# satchel' "$ex" 2>/dev/null; then
  printf 'Hide satchel files from git status in this clone only (.git/info/exclude)? Say y for a repo you only study. [y/N] '
  read -r ans || ans=n
  if [ "$ans" = y ]; then
    mkdir -p "$(dirname "$ex")"
    printf '%s\n' '# satchel' AGENTS.md 'AGENTS.md.bak.*' CLAUDE.md .satchel/ .agents/ .claude/agents/ .claude/skills/ .claude/settings.json \
      .codex/ .opencode/agents/ .github/agents/ .github/hooks/satchel.json docs/satchel/ >> "$ex"
    echo "excluded    satchel paths in $ex (already-tracked files still show)"
  fi
fi
[ "$mode" = combine ] && echo "next: ask your agent to follow .satchel/adopt/MERGE.md, then run your repo's own checks and: sh .satchel/check.sh"
[ "$mode" = combine ] || echo "next: fill in 'This repo' in AGENTS.md, review .satchel/block-destructive.sh, run: sh .satchel/check.sh"
[ "$mode" = combine ] || echo "      to work while you are away: see README 'Loop' (plan, .satchel/verify.sh, then sh .satchel/loop.sh)"
echo "      Codex: trust the project and approve the hook with /hooks. See README 'Permissions'."
[ "$sync_status" -eq 0 ] || rc=$sync_status
exit "$rc"
