#!/usr/bin/env bash
# Source checks for the book. Run from the repository root:
#   bash tools/check_source.sh
# Prints "file:line: rule" for every problem and exits 1 if any is found.
# Rules: no em-dash; no cross-reference to a missing label; no deprecated
# or superseded function names in code chunks; no %>% or setwd() outside the
# section that explains it; no results = TRUE; no text tied to one course or
# to an AI tool; no short row in contributors.csv.

set -u
# Compare bytes, so that a file in another encoding cannot stop awk.
export LC_ALL=C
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
# The files are read twice: first to collect the labels, then to look up
# every reference.
awk '
  pass == 1 {
    s = $0
    while (match(s, /\{#[A-Za-z0-9_:.-]+/)) {
      label[substr(s, RSTART + 2, RLENGTH - 2)] = 1
      s = substr(s, RSTART + RLENGTH)
    }
    next
  }
  {
    s = $0
    while (match(s, /\\@ref\([A-Za-z0-9_:.-]+\)/)) {
      id = substr(s, RSTART + 6, RLENGTH - 7)
      if (id !~ /^(fig|tab|eq):/ && !(id in label)) printf "%s:%d:%s\n", FILENAME, FNR, id
      s = substr(s, RSTART + RLENGTH)
    }
  }
' pass=1 ./*.Rmd pass=2 ./*.Rmd | sed 's|^\./||' |
  report "cross-reference to a missing label"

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

# Rule 4: the book pipes with |>. Only Section 8.1 shows the older %>%.
grep -n '%>%' ./*.Rmd | sed 's|^\./||' | grep -v '^08\.01_The_Pipe\.Rmd:' |
  report "%>%: use |> (only 08.01_The_Pipe.Rmd explains the older pipe)"

# Rule 5: projects and relative paths, not setwd(). Only Section 1.4 names it,
# to say why not to use it.
grep -n 'setwd(' ./*.Rmd | sed 's|^\./||' | grep -v '^01\.04_Working_in_Projects\.Rmd:' |
  report "setwd(): use a project and relative paths (Section 1.4)"

# Rule 6: results = TRUE is not a value knitr knows.
grep -nE '(^|[^A-Za-z0-9_.])results *= *(TRUE|T)([^A-Za-z]|$)' ./*.Rmd | sed 's|^\./||' |
  report "results = TRUE: leave the option out"

# Rule 7: the text serves every reader, so it names no course. The
# Acknowledgement in index.Rmd thanks the courses the book grew out of.
awk '
  FNR == 1 { ack = 0 }
  FILENAME ~ /index\.Rmd$/ && /^# / { ack = ($0 ~ /^# Acknowledgement/) }
  !ack && /(^|[^A-Za-z])(NYU|New York University|GPH-GU|Brightspace|(GitHub|Google) Classroom|Classroom ?50)([^A-Za-z]|$)/ {
    printf "%s:%d:%s\n", FILENAME, FNR, $0
  }
' ./*.Rmd | sed 's|^\./||' | report "text tied to one course"

# Rule 8: no advice about AI tools, which dates too quickly for a book.
grep -nE '(^|[^A-Za-z])(AI|OpenAI|LLMs?|GPT-?[0-9]|ChatGPT|Copilot|Claude|Gemini)([^A-Za-z]|$)|[Aa]rtificial [Ii]ntelligence|[Ll]anguage [Mm]odels?' ./*.Rmd |
  sed 's|^\./||' | report "mention of an AI tool"

# Rule 9: every row of contributors.csv has its four fields. A shorter row
# would print a warning on the Acknowledgement page.
awk -F, '!/^[[:space:]]*$/ && NF < 4 { printf "%s:%d:%s\n", FILENAME, FNR, $0 }' contributors.csv |
  report "contributors.csv: a row needs four fields, login,n,name,blog"

if [ -s "$found" ]; then
  cat "$found"
  exit 1
fi
echo "check_source: all checks passed"
