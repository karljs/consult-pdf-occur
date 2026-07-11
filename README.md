# consult-pdf-occur

Incremental, occur-style search for PDFs in Emacs, built on
[consult](https://github.com/minad/consult) and
[pdf-tools](https://github.com/vedang/pdf-tools).

`M-x consult-pdf-occur` in a `pdf-view-mode` buffer searches the
document live as you type, like `consult-line`:

- Results update on every keystroke; additional space-separated terms
  narrow them (each term is an Emacs regexp).
- Moving through the candidates previews each match in the PDF itself,
  jumping to the page and highlighting the exact match region.
- `RET` stays on the selected match; aborting restores the page you
  started on.

Searching and highlighting are done by the pdf-tools `epdfinfo` server,
the same machinery behind `pdf-occur` and `pdf-isearch`.

## Requirements

- Emacs 29.1+
- consult 2.0+
- pdf-tools (installed and working, i.e. `pdf-tools-install` succeeds)

## Installation

Until it is on an archive, use `package-vc-install`, or with
use-package:

```elisp
(use-package consult-pdf-occur
  :vc (:url "https://github.com/karljs/consult-pdf-occur")
  :after pdf-tools
  :demand t
  :bind (:map pdf-view-mode-map
              ("M-s o" . consult-pdf-occur)))
```

For a local checkout, replace `:vc (...)` with
`:load-path "path/to/consult-pdf-occur"`.

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
