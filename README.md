# r02pro_source

Source files for the book *R Programming: Zero to Pro*, published at https://r02pro.github.io/.

The companion R package is **r02pro**, available on [CRAN](https://cran.r-project.org/package=r02pro).

## Building the book

The book is written in R Markdown and built with [bookdown](https://bookdown.org/). It needs R 4.2.0 or later and the packages listed in the step "Install R packages" of `.github/workflows/bookdown.yml`. Install them once, then run from the repository root:

```r
bookdown::render_book("index.Rmd", "bookdown::gitbook")
```

The result is written to `_book/`. Every push to `main` is built and deployed by the workflow in `.github/workflows/bookdown.yml`.

Before committing, run the source checks:

```bash
bash tools/check_source.sh
```

## Contributing

Corrections and suggestions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).
