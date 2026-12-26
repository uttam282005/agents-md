#!/usr/bin/env bash
# Runs install.sh against the local template and checks the generated AGENTS.md.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
export AGENTS_MD_BASE_URL="file://$here"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fail() { echo "FAIL: $*" >&2; exit 1; }

run() { (cd "$work" && rm -f AGENTS.md CLAUDE.md && bash "$here/install.sh" "$@" 2>/dev/null </dev/null); }
has() { grep -qxF -- "$1" "$work/AGENTS.md" || fail "missing '$1' for: $2"; }
lacks() { ! grep -qF -- "$1" "$work/AGENTS.md" || fail "unexpected '$1' for: $2"; }

run go,py
has "### Go" "go,py"; has "### Python" "go,py"; has "## 2. Language-specific rules" "go,py"
lacks "### Rust" "go,py"; lacks "<!--" "go,py"; lacks "Rust API" "go,py"
grep -qx "@AGENTS.md" "$work/CLAUDE.md" || fail "CLAUDE.md not written"

run 2 ts
has "### Rust" "2 ts"; has "### TypeScript / JavaScript" "2 ts"; lacks "### Go" "2 ts"

run none
lacks "## 2." "none"; ! grep -q "^### [A-Z]" "$work/AGENTS.md" || fail "language section left for: none"; has "## 3. Definition of done" "none"
! grep -v '^$' "$work/AGENTS.md" | uniq -d | grep -qx -- '---' || fail "back-to-back separators for: none"

run all
[[ $(grep -c '^### [A-Z]' "$work/AGENTS.md") -eq 8 ]] || fail "all: expected 8 language sections"
diff <(grep -v '^<!--' "$here/AGENTS.md") "$work/AGENTS.md" >/dev/null || fail "all: should equal template minus markers"

if run cobol; then fail "unknown language accepted"; fi

echo "ok"
