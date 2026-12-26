#!/usr/bin/env bash
# Generate an AGENTS.md for the current project, keeping only the languages you pick.
#
#   curl -fsSL https://raw.githubusercontent.com/uttam282005/agents-md/main/install.sh | bash
#   curl -fsSL .../install.sh | bash -s -- go python     # skip the prompt
set -euo pipefail

BASE_URL="${AGENTS_MD_BASE_URL:-https://raw.githubusercontent.com/uttam282005/agents-md/main}"
OUT="AGENTS.md"
# Keys must match the <!-- lang:KEY --> markers in AGENTS.md.
LANGS=(go rust python typescript cpp c shell sql)
LABELS=("Go" "Rust" "Python" "TypeScript / JavaScript" "C++" "C" "Shell (Bash)" "SQL")

die() { echo "error: $*" >&2; exit 1; }

# Under `curl | bash` stdin is the script itself, so prompts read from the terminal.
ask() {
  local reply
  read -r -p "$1" reply </dev/tty || die "no terminal to prompt on; pass languages as arguments: bash -s -- go python"
  printf '%s' "$reply"
}

# Turn words like "1 ts,py" into canonical keys. Prints keys, fails on the first unknown word.
resolve() {
  local word i
  for word in ${*//,/ }; do
    word="${word,,}"
    case "$word" in
      all) printf '%s\n' "${LANGS[@]}"; continue ;;
      none) continue ;;
      golang) word=go ;;
      rs) word=rust ;;
      py) word=python ;;
      ts | js | javascript | node) word=typescript ;;
      c++ | cxx) word=cpp ;;
      bash | sh) word=shell ;;
      postgres | mysql | sqlite) word=sql ;;
    esac
    if [[ "$word" =~ ^[0-9]+$ ]] && ((word >= 1 && word <= ${#LANGS[@]})); then
      echo "${LANGS[word - 1]}"
      continue
    fi
    for i in "${LANGS[@]}"; do [[ "$i" == "$word" ]] && { echo "$i"; continue 2; }; done
    echo "unknown language: $word" >&2
    return 1
  done
}

pick_interactively() {
  local i reply keys
  echo "Which languages does this project use?" >&2
  for i in "${!LANGS[@]}"; do printf '  %d) %s\n' $((i + 1)) "${LABELS[i]}" >&2; done
  while true; do
    reply=$(ask "Numbers or names, e.g. '1 3' or 'go python' ('all' / 'none'): ")
    # Capture first so a half-valid answer like "go cobol" prints nothing.
    if [[ -n "$reply" ]] && keys=$(resolve "$reply"); then echo "$keys"; return; fi
    echo "Try again." >&2
  done
}

main() {
  local selected
  if (($#)); then
    selected=$(resolve "$@") || die "valid languages: ${LANGS[*]} all none"
  else
    selected=$(pick_interactively)
  fi
  selected=$(sort -u <<<"$selected" | paste -sd, -)

  if [[ -e "$OUT" ]]; then
    [[ "$(ask "$OUT already exists. Overwrite? [y/N] ")" == [yY]* ]] || die "left $OUT unchanged"
  fi

  tmp=$(mktemp -d) # global: the EXIT trap runs after main returns
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "$BASE_URL/AGENTS.md" -o "$tmp/template.md" || die "could not download $BASE_URL/AGENTS.md"

  # Keep text outside markers and inside selected ones; drop the markers; squeeze blank
  # lines and back-to-back '---' left behind by removed sections.
  awk -v sel="$selected" '
    BEGIN { n = split(sel, a, ","); for (i = 1; i <= n; i++) want[a[i]] = 1; keep = 1 }
    /^<!-- lang:[^ ]+ -->$/ {
      k = $0; sub(/^<!-- lang:/, "", k); sub(/ -->$/, "", k)
      keep = (k == "*") ? n > 0 : (k in want); next
    }
    /^<!-- \/lang:[^ ]+ -->$/ { keep = 1; next }
    !keep { next }
    /^$/ { blank = 1; next }
    /^---$/ && last == "---" { next }
    { if (blank && printed) print ""; blank = 0; print; last = $0; printed = 1 }
  ' "$tmp/template.md" >"$tmp/out.md"
  mv "$tmp/out.md" "$OUT"
  echo "Wrote $OUT (languages: ${selected:-none})" >&2

  if [[ ! -e CLAUDE.md ]]; then
    echo "@AGENTS.md" >CLAUDE.md
    echo "Wrote CLAUDE.md (imports AGENTS.md)" >&2
  elif ! grep -qxF "@AGENTS.md" CLAUDE.md; then
    echo "note: CLAUDE.md exists; add a line '@AGENTS.md' to it so Claude Code reads these rules" >&2
  fi
}

main "$@"
