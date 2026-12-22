#!/bin/sh
# satchel PreToolUse hook: block clearly destructive actions.
# Reads the tool-call JSON on stdin and greps the RAW TEXT (no JSON parsing,
# no jq). It is a guardrail, not a security boundary: it can false-positive
# when a command merely mentions a blocked pattern, and a determined caller
# can evade it. No network, no files written, deterministic.
# Exit 2 + reason on stderr = block (Claude Code, Copilot CLI). Exit 0 = allow.

input=$(cat)

deny() {
  echo "satchel: blocked: $1" >&2
  exit 2
}

has() { printf '%s' "$input" | grep -Eq -- "$1"; }

# 1. rm -r/-f on filesystem root, home, or their wildcards (not ./build, /tmp/x).
has 'rm +(-[A-Za-z-]+ +)+(/|~|\$HOME|/\*|~/\*)([ ";&|*\\]|$)' &&
  deny "rm -rf on root or home"

# 2. force push (-f, --force, --force-with-lease) of main/master/production.
has 'git +push[^"|;&]* (-f|--force[A-Za-z-]*)([ "]|$)' &&
  has 'git +push[^"|;&]*[ :+](main|master|production)([ "\\]|$)' &&
  deny "force-push to a protected branch"

has 'git +push[^"|;&]* \+(main|master|production)([ "\\]|$)' &&
  deny "force-push (+refspec) to a protected branch"

# 3. writing to .env or key files: Write/Edit file_path, or shell redirection.
has '("file_path" *: *"|>+ *)[^" ]*(\.env(\.(local|production|prod|development|dev))?|id_(rsa|ed25519|ecdsa)|\.pem|\.key)("| |$)' &&
  deny "write to .env or key file"

exit 0
