#!/usr/bin/env bash
# Render the Quarto example documents in examples/quarto/ and save a picture
# of each rendered page in pics/quarto_<name>.png.
#
# The book is built with bookdown, which cannot run a .qmd file, so the
# pictures of the rendered examples are made here and committed. Run this
# script again whenever a file in examples/quarto/ changes:
#
#   bash tools/render_quarto_examples.sh
#
# Needs: quarto, Google Chrome (or set CHROME to a Chromium binary), and the
# R package magick.
set -euo pipefail
cd "$(dirname "$0")/.."

CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

for q in examples/quarto/*.qmd; do
  name="$(basename "$q" .qmd)"
  cp "$q" "$work/"
  quarto render "$work/$name.qmd" --to html --quiet
  "$CHROME" --headless --disable-gpu --hide-scrollbars \
    --force-device-scale-factor=2 --window-size=760,2400 \
    --screenshot="$work/$name.png" "file://$work/$name.html" >/dev/null 2>&1
  # Cut the empty space below the page and add a thin frame.
  Rscript -e '
    a <- commandArgs(TRUE)
    img <- magick::image_read(a[1])
    img <- magick::image_trim(img)
    img <- magick::image_border(img, "white", "40x40")
    img <- magick::image_border(img, "#bbbbbb", "2x2")
    magick::image_write(img, a[2])
  ' "$work/$name.png" "pics/quarto_${name//-/_}.png"
  echo "wrote pics/quarto_${name//-/_}.png"
done

quarto --version > examples/quarto/RENDERED_WITH.txt
