;;; consult-pdf-occur.el --- Incrementally search PDFs with consult -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Karl Smeltzer

;; Author: Karl Smeltzer <heyitskarl@karlsmeltzer.com>
;; Maintainer: Karl Smeltzer <heyitskarl@karlsmeltzer.com>
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1") (consult "2.0") (pdf-tools "1.1"))
;; Keywords: files, multimedia, matching
;; URL: https://github.com/karljs/consult-pdf-occur

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; `consult-pdf-occur' incrementally searches the PDF displayed in the
;; current buffer, in the style of `consult-line': results update live
;; as you type and further space-separated terms narrow them.  Moving
;; through the candidates previews each match in the PDF itself,
;; selecting one jumps to its page and highlights it, and aborting
;; restores the original page.
;;
;; Searching, rendering, and highlighting are provided by the pdf-tools
;; epdfinfo server.  Bind the command in `pdf-view-mode-map', e.g.:
;;
;;   (define-key pdf-view-mode-map (kbd "M-s o") #'consult-pdf-occur)

;;; Code:

(require 'consult)
(require 'pdf-info)
(require 'pdf-view)
(require 'pdf-isearch)
(require 'pdf-util)

(defvar consult-pdf-occur-history nil
  "Input history for `consult-pdf-occur'.")

(defun consult-pdf-occur--candidates (buf input)
  "Query epdfinfo for INPUT matches in PDF buffer BUF."
  (pcase-let ((`(,regexps . ,hl) (consult--compile-regexp input 'emacs t))
              (case-fold-search t)
              (idx 0))
    (cl-loop for match in (and regexps
                               (pdf-info-search-regexp
                                (consult--convert-regexp (car regexps) 'pcre)
                                nil 'invalid-regexp buf))
             for page = (cdr (assq 'page match))
             for text = (substring-no-properties (cdr (assq 'text match)))
             when (cl-loop for re in (cdr regexps)
                           always (string-match-p re text))
             collect (let ((cand (concat
                                  (propertize (format "%4d " page)
                                              'face 'consult-line-number-prefix)
                                  (funcall hl text)
                                  (consult--tofu-encode (cl-incf idx)))))
                       (put-text-property 0 1 'consult-pdf-occur--match
                                          (cons page (cdr (assq 'edges match)))
                                          cand)
                       cand))))

(defun consult-pdf-occur--goto (match)
  "Show MATCH, a cons (PAGE . EDGES), in the selected PDF window."
  (pdf-view-goto-page (car match))
  (let ((pixels (pdf-util-scale-relative-to-pixel (cdr match)))
        (pdf-isearch-batch-mode t))
    (pdf-isearch-hl-matches pixels nil t)
    (pdf-isearch-focus-match-batch pixels)))

(defun consult-pdf-occur--state ()
  "Return a consult state function previewing matches in the PDF."
  (let ((start-page (pdf-view-current-page)))
    (lambda (action cand)
      (when (derived-mode-p 'pdf-view-mode)
        (let ((match (and cand (get-text-property
                                0 'consult-pdf-occur--match cand))))
          (pcase action
            ('preview (if match
                          (consult-pdf-occur--goto match)
                        (pdf-view-goto-page start-page)))
            ('return (when match (consult-pdf-occur--goto match)))))))))

;;;###autoload
(defun consult-pdf-occur ()
  "Incrementally search the current PDF, like `consult-line'."
  (interactive)
  (unless (derived-mode-p 'pdf-view-mode)
    (user-error "Not in a pdf-view buffer"))
  (consult--read
   (consult--dynamic-collection
     ;; consult dispatches on (func-arity FUN); must be exactly (1 . 1)
     (let ((buf (current-buffer)))
       (lambda (input) (consult-pdf-occur--candidates buf input))))
   :prompt "Search pdf: "
   :require-match t
   :sort nil
   :history '(:input consult-pdf-occur-history)
   :lookup #'consult--lookup-member
   :state (consult-pdf-occur--state)))

(provide 'consult-pdf-occur)
;;; consult-pdf-occur.el ends here
