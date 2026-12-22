#!/bin/sh
# satchel install: copy the kit into a target repo, then generate adapters.
# Usage: sh install.sh <target-repo-dir>
# Idempotent. If a file exists and differs, asks (y/N on stdin) and backs it up first.
# Anything it does is printed. Removal: delete the paths listed in <target>/.satchel/manifest.
set -u

[ $# -eq 1 ] && [ -d "$1" ] || { echo "usage: sh install.sh <existing-target-dir>" >&2; exit 1; }
SRC=$(cd "$(dirname "$0")" && pwd)
T=$(cd "$1" && pwd)
[ "$T" != "$SRC" ] || { echo "target is the kit itself" >&2; exit 1; }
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

put AGENTS.md AGENTS.md
for f in $(cd "$SRC" && ls .agents/skills/*/SKILL.md .agents/agents/*.md); do put "$f" "$f"; done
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
echo "manifest    .satchel/manifest ($(wc -l < "$T/.satchel/manifest" | tr -d ' ') paths)"
echo "next: review .satchel/block-destructive.sh, then run: sh .satchel/check.sh"
exit "$sync_status"
