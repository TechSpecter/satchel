#!/bin/sh
# satchel PreToolUse hook: block clearly destructive actions and secret leaks.
# Reads the tool-call JSON on stdin and greps the RAW TEXT (no JSON parsing,
# no jq). It is a guardrail, not a security boundary: it can false-positive
# when a command merely mentions a blocked pattern, and a determined caller
# can evade it. No network, no files written, deterministic.
# Default: exit 2 + reason on stderr = block (Claude Code, Copilot CLI, Codex).
# --json: exit 0 + {"decision":"deny"} on stdout (Antigravity, where a non-zero
# exit fails open). Allow = exit 0 with no output.

input=$(cat)

mode=default; [ "${1:-}" = "--json" ] && mode=json
# The reason reaches the agent, so it says what to do instead (harness engineering: actionable errors).
deny() {
  msg="satchel: blocked: $1. Do not retry or work around this; tell the user what you wanted to do and let them run it."
  if [ "$mode" = json ]; then
    printf '{"decision":"deny","reason":"%s"}\n' "$msg"; exit 0
  fi
  echo "$msg" >&2
  exit 2
}

has() { printf '%s' "$input" | grep -Eq -- "$1"; }

# 1. rm -r/-f on filesystem root, home, or their wildcards (not ./build, /tmp/x).
# shellcheck disable=SC2016 # \$HOME is a regex for the literal text, so it must not expand
has 'rm +(-[A-Za-z-]+ +)+(\\?["'"'"'])?(/|~/?|\$HOME/?)(\\?["'"'"'])?/?([ "'"'"';&|*\\]|$)' &&
  deny "rm -rf on root or home"

# 2. force push (-f, --force, --force-with-lease) of main/master/production.
G='git +(-C +[^ ]+ +)?push[^"|;&]*' # a git push, also with -C <dir>
has "$G"' (-[A-Za-z]*f[A-Za-z]*|--force[A-Za-z-]*)([ "]|$)' &&
  has "$G"'[ :+](refs/heads/)?(main|master|production)([ ";&|\\]|$)' &&
  deny "force-push to a protected branch"

has "$G"' [+:](refs/heads/)?(main|master|production)([ ";&|\\]|$)' &&
  deny "force-push (+refspec) or deletion of a protected branch"

# 3. writing to .env or key files: any *path/*file JSON key, a patch header, or shell redirection.
has '("[A-Za-z_]*([Pp]ath|[Ff]ile)\\?" *: *\\?"|(Add|Update) File: |>+ *)[^" ]*(\.env(\.(local|production|prod|development|dev|staging))?|id_(rsa|ed25519|ecdsa)|\.pem|\.key)("|\\| |$)' &&
  deny "write to .env or key file"

# 4. secret-looking values in any tool input (keep in sync with check.sh).
has 'AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[A-Za-z0-9]{36}|(^|[^A-Za-z0-9]|\\[ntr])sk-[A-Za-z0-9_-]{20,}|xox[abp]-[A-Za-z0-9-]{10,}' &&
  deny "secret-looking value in tool input"

# 5. Match only inside a shell command string: at a command word outside quotes and before any
# heredoc, so a written file that mentions these is allowed. A guardrail: sh -c "..." gets past.
cmd=$input; has '"toolArgs" *:' && cmd=$(printf '%s' "$input" | sed 's/\\\(["\\]\)/\1/g') # Copilot: args are an encoded string
dq='\\"([^"\\]|\\[^"]|\\\\\\")*\\"'; sq="'([^'\"\\\\]|\\\\.)*'" # quoted text, as JSON writes it
u="([^\"'\\\\<;&|]|\\\\[^\"n]|<[^<\"\\\\]|>&|$dq|$sq)" # one step that does not end a command
at="\"(command|CommandLine)\" *: *\"(($u|[;&|(]|\\\\n)*([;&|(]|\\\\n))? *(sudo +)?"
has '"command" *: *"\*\*\* Begin Patch' && at='no-shell-command' # a Codex patch is file text
run() { printf '%s' "$cmd" | grep -Eq -- "$at$1"; }; end='([ ;&|)"\\]|$)'
run "rm +(-[A-Za-z-]+ +)*(-[A-Za-z]*[rR][A-Za-z]*|--recursive) +([^ ;&|\"'\\\\]+ +)*(\\./)?\\*$end" && deny "rm -r on everything in a folder"
run "(curl|wget) $u*(\\|$u+)*\\| *(sudo +)?(/usr/bin/|/bin/)?(ba|z|da)?sh$end" && deny "piping a download into a shell"
run "((cat|less|more|head|tail|grep|awk|sed|cp|scp|base64|xxd|od|strings|source) +$u*|$u*< *)([^ ;&|\"'<>\\\\]*|(\\\\\"|')[^\"'\\\\]*/)\\.aws/credentials([ ;&|()<>'\`*?{\"\\\\]|\$)" && deny "reading AWS credentials"

# 6. losing work, skipping checks, or destroying infrastructure
g='git +(-C +[^ ]+ +)?'; w="([^ ;&|\"'\\\\]+ +)*" # w: any plain words
run "$g(reset +$w--hard|clean +$w(-[A-Za-z]*f[A-Za-z]*|--force)|(checkout|restore) +$w\\.)$end" && deny "discarding uncommitted work"
fp='(-f|--force[a-z-]*)'; fl='( +-[^ ;&|"]+)*'
run "${g}push($fl +$fp$fl( +[A-Za-z0-9_.][^ ;&|\"]*)?|$fl +[A-Za-z0-9_.][^ ;&|\"]*$fl +$fp$fl) *([;&|)\"\\]|\$)" && deny "force-push without a named branch"
run "$g(commit|push) $u*--no-verify$end" && deny "skipping git hooks"
run "rm +(-[A-Za-z-]+ +)+([^ ;&|\"']*/)?\\.git/?$end" && deny "deleting the git history"
run "(terraform|tofu) +$w(destroy|apply +$w-auto-approve)$end" && deny "changing live infrastructure without a review"
run "${g}add +$w([^ ;&|\"']*/)?\\.env(\\.(local|production|prod|development|dev|staging))?$end" && deny "committing a .env file"

# 7. the guard itself, always; in an unattended loop also the checks, the settings and publishing
p='\.satchel/block-destructive\.sh'
[ -z "${SATCHEL_LOOP:-}" ] || p='(\.satchel/[a-z-]+\.sh|\.claude/settings(\.local)?\.json|\.(codex|agents)/hooks\.json)'
has "(\"[A-Za-z_]*([Pp]ath|[Ff]ile)\\\\?\" *: *\\\\?\"|(Add|Update|Delete) File: )[^\" ]*$p" && ! has '"tool_name" *: *"(Read|Grep|Glob)"' &&
  deny "changing satchel's own guard files"
run "((rm|mv|cp|tee|chmod|ln|sed +-i) +$u*|$u*> *)$p" && deny "changing satchel's own guard files"
[ -z "${SATCHEL_LOOP:-}" ] || ! run "(${g}push|gh +(pr|release|repo) +(create|merge|delete)|(npm|pnpm|yarn|cargo) +publish)$end" ||
  deny "publishing from an unattended loop"

exit 0
