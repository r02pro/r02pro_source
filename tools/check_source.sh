#!/usr/bin/env bash
# Source checks for the book. Run from the repository root:
#   bash tools/check_source.sh
# Prints "file:line: rule" for every problem and exits 1 if any is found.
# Rules: no em-dash; no cross-reference to a missing label; no deprecated
# or superseded function names in code chunks.

set -u
cd "$(dirname "$0")/.."

# Problems are collected in a file, not a variable: report() is used at the
# end of pipelines, where bash runs it in a subshell that cannot set one.
found=$(mktemp)
trap 'rm -f "$found"' EXIT
report() { # rule-name, then matching lines on stdin as file:line:text
  local rule="$1" line
  while IFS= read -r line; do
    [ -z "$line" ] && continue
    printf '%s: %s\n' "$(printf '%s' "$line" | cut -d: -f1,2)" "$rule" >> "$found"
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

# Rule 3: no deprecated or superseded function names inside code chunks.
# Prose may still name an old function (for readers who meet it in older
# code); only lines between code fences are checked.
in_chunks() { # extended regex; prints file:line:text for matches inside chunks
  awk -v pat="$1" '
    FNR == 1 { inside = 0 }
    /^[[:space:]]*```/ { inside = !inside; next }
    inside && $0 ~ pat { printf "%s:%d:%s\n", FILENAME, FNR, $0 }
  ' ./*.Rmd | sed 's|^\./||'
}
in_chunks '\\.\\.[a-z_]+\\.\\.' |
  report "ggplot2 ..name.. notation: use after_stat(name)"
in_chunks 'geom_(line|path|step|smooth|density|segment|abline|hline|vline)\\([^+]*[^a-z_.]size *=' |
  report "size on a line geom: use linewidth"
in_chunks 'trans *= *"' |
  report "trans argument: use transform, or scale_x_log10() and friends"
in_chunks '(^|[^a-zA-Z0-9_.])(top_n|sample_n|sample_frac)\\(' |
  report "superseded dplyr function: use slice_max(), slice_min() or slice_sample()"
in_chunks '(^|[^a-zA-Z0-9_.])transmute\\(' |
  report "transmute(): use mutate(.keep = \"none\")"
in_chunks '(^|[^a-zA-Z0-9_.])(separate|extract|gather|spread)\\(' |
  report "superseded tidyr function: use separate_wider_*() or pivot_*()"
in_chunks '(^|[^a-zA-Z0-9_.])map_df[rc]?\\(' |
  report "superseded purrr function: use map() with list_rbind() or list_cbind()"
in_chunks '(^|[^a-zA-Z0-9_.])(aes_string|qplot)\\(' |
  report "deprecated ggplot2 function"
in_chunks '(^|[^a-zA-Z0-9_.])require\\(' |
  report "require(): use library(), or pkg::fun() inside a function"

if [ -s "$found" ]; then
  cat "$found"
  exit 1
fi
echo "check_source: all checks passed"
