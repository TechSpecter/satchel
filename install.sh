#!/bin/sh
# satchel install: copy the kit into a target repo (a clone, an existing project or a new one),
# then generate the adapters for Claude Code, Copilot, Codex, OpenCode and Antigravity.
# Usage: sh install.sh [target-dir]    (no argument: asks for the path)
# Idempotent. If a file exists and differs, asks (y/N on stdin) and backs it up first.
# AGENTS.md is merged, not replaced: satchel's rules live in a marked block.
# Anything it does is printed. Removal: delete the paths listed in <target>/.satchel/manifest.
set -u

SRC=$(cd "$(dirname "$0")" && pwd)
target=${1:-}
if [ -z "$target" ]; then
  printf 'Path of the repo to install satchel into (cloned, existing or new): '
  read -r target || target=
fi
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
[ -e "$T/.git" ] || echo "note: $T is not a git repo; the Codex and Antigravity hooks find the repo root with git, so run 'git init' there"
stamp=$(date +%Y%m%d%H%M%S)
list=$(mktemp)

put() { # source-relative-path destination-relative-path
  dest=$T/$2
  mkdir -p "$(dirname "$dest")"
  if [ ! -e "$dest" ]; then
    cp "$SRC/$1" "$dest"; echo "installed   $2"
  elif cmp -s "$SRC/$1" "$dest"; then
    echo "unchanged   $2"
  else
    printf 'differs: %s. Back up to %s.bak.%s and overwrite? [y/N] ' "$2" "$2" "$stamp"
    read -r ans || ans=n
    if [ "$ans" = y ]; then
      cp "$dest" "$dest.bak.$stamp"; cp "$SRC/$1" "$dest"
      echo "overwrote   $2 (backup: $2.bak.$stamp)"
    else
      echo "kept yours  $2"
    fi
  fi
  echo "$2" >> "$list"
}

# AGENTS.md: satchel owns only the marked block; text outside it (e.g. "## This repo") is yours.
BEGIN='<!-- satchel:begin (managed by satchel install.sh; edit outside this block) -->'
blk=$(mktemp)
{ echo "$BEGIN"; cat "$SRC/AGENTS.md"; echo '<!-- satchel:end -->'; } > "$blk"
A=$T/AGENTS.md
if [ ! -e "$A" ] || cmp -s "$SRC/AGENTS.md" "$A"; then   # new, or an older satchel copy
  { printf '# AGENTS.md\n\n## This repo\n\nWhat it is: (fill in)\nRun: (fill in)  Test: (fill in)  Lint: (fill in)  Build: (fill in)\n'
    printf '<!-- Agents: fill these from verified repo files and propose the edit (satchel rule 9). -->\n\n'
    cat "$blk"; } > "$A"; echo "installed   AGENTS.md (fill in its 'This repo' section)"
elif grep -q '<!-- satchel:begin' "$A"; then
  awk -v f="$blk" 'BEGIN { while ((getline l < f) > 0) b = b l "\n" }
    /<!-- satchel:begin/ { printf "%s", b; skip = 1; next } /<!-- satchel:end/ { skip = 0; next } !skip' "$A" > "$A.new"
  if cmp -s "$A" "$A.new"; then rm -f "$A.new"; echo "unchanged   AGENTS.md"; else mv "$A.new" "$A"; echo "updated     AGENTS.md (satchel block)"; fi
else
  printf 'AGENTS.md exists. Append the satchel rules as a marked block (your text is kept)? [y/N] '
  read -r ans || ans=n
  if [ "$ans" = y ]; then
    cp "$A" "$A.bak.$stamp"; { printf '\n'; cat "$blk"; } >> "$A"; echo "appended    AGENTS.md (backup: AGENTS.md.bak.$stamp)"
  else
    echo "NEEDS ACTION: AGENTS.md kept as is; satchel rules are not loaded until you re-run and answer y" >&2
  fi
fi
rm -f "$blk"
for f in $(cd "$SRC" && find .agents -type f ! -name '.DS_Store' | sort); do put "$f" "$f"; done
put sync.sh .satchel/sync.sh
put check.sh .satchel/check.sh
put hooks/block-destructive.sh .satchel/block-destructive.sh

(cd "$T" && sh .satchel/sync.sh all) > "$list.gen"
sync_status=$?
cat "$list.gen"
sed -n 's/^GENERATED //p' "$list.gen" >> "$list"
# keep earlier entries: a re-run only reports files it newly generated
{ echo ".satchel/manifest"; cat "$list"; cat "$T/.satchel/manifest" 2>/dev/null; } | sort -u > "$list.new"
cp "$list.new" "$T/.satchel/manifest"
rm -f "$list" "$list.gen" "$list.new"
echo "manifest    .satchel/manifest ($(wc -l < "$T/.satchel/manifest" | tr -d ' ') paths; AGENTS.md is not listed, remove its satchel block by hand)"
# Optional: keep satchel out of git status in a repo you only study (local to this clone, not committed).
ex=$(git -C "$T" rev-parse --git-path info/exclude 2>/dev/null) && case $ex in /*) ;; *) ex=$T/$ex ;; esac
if [ -n "${ex:-}" ] && ! grep -q '^# satchel' "$ex" 2>/dev/null; then
  printf 'Hide satchel files from git status in this clone only (.git/info/exclude)? Say y for a repo you only study. [y/N] '
  read -r ans || ans=n
  if [ "$ans" = y ]; then
    mkdir -p "$(dirname "$ex")"
    printf '%s\n' '# satchel' AGENTS.md 'AGENTS.md.bak.*' CLAUDE.md .satchel/ .agents/ .claude/agents/ .claude/skills/ .claude/settings.json \
      .codex/ .opencode/agents/ .github/agents/ .github/hooks/satchel.json docs/satchel/ >> "$ex"
    echo "excluded    satchel paths in $ex (already-tracked files still show)"
  fi
fi
echo "next: fill in 'This repo' in AGENTS.md, review .satchel/block-destructive.sh, run: sh .satchel/check.sh"
echo "      Codex: trust the project and approve the hook with /hooks. See README 'Permissions'."
exit "$sync_status"
