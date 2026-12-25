# Redirect pages

Each `.html` file in this folder keeps an old page address working after its
section was removed, renamed, or merged. A page sends the reader to the section
that replaced it.

The book is built with `split_by: section`, so every section is a page whose
name is the section's `{#label}`. Removing a section removes its page, and
links to it from other sites would break.

The build workflow (`.github/workflows/bookdown.yml`) copies these files into
`_book/` after the book is built. To build locally with the redirects:

    Rscript -e 'bookdown::render_book("index.Rmd", "bookdown::gitbook")'
    cp redirects/*.html _book/

To add a redirect, copy an existing file, name it after the removed label, and
change the two places that hold the new address. The build fails if a redirect
has the same name as a page the book still produces.
