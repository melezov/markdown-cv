# Markdown CV

Convert Markdown CVs to nicely typeset PDFs using Pandoc + XeLaTeX with the [eisvogel](https://github.com/Wandmalfarbe/pandoc-latex-template) template.

### Usage

1. Drop one or more `.md` files into this directory.
2. Run `make.bat`.
3. A `.pdf` is produced next to each `.md`, and (by default) opened in your default PDF viewer.

Prerequisites:

- Docker needs to be up and running
- Need to be online for the first time to pull the Pandoc image and download Google Fonts (works offline after that)

### Tweaking

You can change the CV font by tweaking the `CV_FONT*` variables, the default is [Poppins](https://fonts.google.com/specimen/Poppins?preview.script=Latn&preview.lang=en_Latn) since it's easy on the eyes.

### License

Released into the public domain under the [Unlicense](UNLICENSE).
