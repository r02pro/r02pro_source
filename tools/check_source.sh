#!/usr/bin/env bash
# Source checks for the book. Run from the repository root:
#   bash tools/check_source.sh
# Prints "file:line: rule" for every problem and exits 1 if any is found.

set -u
cd "$(dirname "$0")/.."

fail=0
report() { # rule-name, then matching lines on stdin as file:line:text
  local rule="$1" line
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    printf '%s: %s\n' "$(printf '%s' "$line" | cut -d: -f1,2)" "$rule"
    fail=1
  done
}

# Rule 1: no em-dash in prose. Rephrase with commas, colons or two sentences.
grep -n $'\xe2\x80\x94' ./*.Rmd | sed 's|^\./||' | report "em-dash"

# Rule 2: every section cross-reference \@ref(id) points at an existing {#id}.
# Figure, table and equation references (fig:, tab:, eq:) use chunk labels
# and are checked by the build instead.
tmp=$(mktemp)
labels=$(grep -ohE '\{#[A-Za-z0-9_:.-]+' ./*.Rmd | sed 's/^{#//' | sort -u)
grep -noE '\\@ref\([A-Za-z0-9_:.-]+\)' ./*.Rmd | sed 's|^\./||' |
while IFS= read -r hit; do
  id=$(printf '%s' "$hit" | sed -E 's/.*\\@ref\(([^)]*)\)/\1/')
  case "$id" in fig:*|tab:*|eq:*) continue ;; esac
  printf '%s\n' "$labels" | grep -qxF -- "$id" || printf '%s\n' "$hit"
done > "$tmp"
report "cross-reference to a missing label" < "$tmp"
rm -f "$tmp"

if [ "$fail" -eq 0 ]; then
  echo "check_source: all checks passed"
fi
exit "$fail"
