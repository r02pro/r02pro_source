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

To add a redirect, copy an existing file and name it after the removed label.
The new address sits in three places: the canonical link (the full address,
without any `#part`), the refresh line, and the link in the body. Rewrite the
sentence in the body as well, so that it says where this section went.

A redirect may point at a subsection: `page.html#label`. Only chapters and
sections become pages; a subsection label never does. So when a removed
section lives on as a subsection of another page, the subsection may keep the
old label, and the redirect of the same name sends readers to it.

The build fails if a redirect has the same name as a page the book still
produces.
