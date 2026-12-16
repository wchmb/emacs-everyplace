;;; emacs-everyplace.el --- Edit any macOS text field in Emacs -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Alejandro Blasco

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

;; Edit the text field of any macOS app in an Emacs frame.  macOS only.
;; Bind a global hotkey to run
;;   emacsclient --eval "(emacs-everyplace)"
;; The app's selection is copied into an Org buffer.
;;   C-c C-c        pastes it back
;;   C-u C-c C-c    pastes it back as GitHub-flavoured Markdown (pandoc)
;;   C-c C-k        returns without pasting
;; Copy and paste are System Events keystrokes, so Emacs needs
;; Accessibility permission.

;;; Code:

(declare-function evil-insert-state "evil-states")

(defvar-local emacs-everyplace-app nil
  "Bundle ID of the app to paste back into.")

(defun emacs-everyplace-org-to-gfm (text)
  "Convert Org TEXT to GitHub-flavoured Markdown with pandoc."
  (with-temp-buffer
    (insert text)
    ;; --wrap=none stops pandoc hard-wrapping lines at 72 columns.
    (call-process-region (point-min) (point-max) "pandoc" t t nil
                         "-f" "org" "-t" "gfm" "--wrap=none")
    (string-trim-right (buffer-string))))

(defun emacs-everyplace--osascript (callback &rest lines)
  "Run AppleScript LINES (nils skipped), then CALLBACK with its output.
osascript can take seconds to exit, so it runs async: waiting on it with
`call-process' freezes Emacs."
  (let ((buf (generate-new-buffer " *emacs-everyplace-osascript*")))
    (make-process
     :name "emacs-everyplace-osascript" :buffer buf :noquery t
     :command (cons "osascript"
                    (mapcan (lambda (l) (list "-e" l)) (delq nil lines)))
     :sentinel (lambda (_proc _event)
                 (let ((out (with-current-buffer buf
                              (string-trim (buffer-string)))))
                   (kill-buffer buf)
                   (when callback (funcall callback out)))))))

(define-minor-mode emacs-everyplace-mode
  "Edit text for another macOS app."
  :keymap (define-keymap
            "C-c C-c" #'emacs-everyplace-finish
            "C-c C-k" (lambda () (interactive) (emacs-everyplace-finish nil t))))

;;;###autoload
(defun emacs-everyplace ()
  "Edit the focused app's text field in a new Emacs frame."
  (interactive)
  (let ((before (gui-get-selection 'CLIPBOARD)))
    (emacs-everyplace--osascript
     (lambda (app)
       (let ((after (gui-get-selection 'CLIPBOARD))
             (frame (make-frame '((name . "Emacs Everyplace")
                                  (width . 100) (height . 20)))))
         (select-frame-set-input-focus frame)
         (switch-to-buffer (generate-new-buffer "*emacs-everyplace*"))
         (org-mode)
         (when (and after (not (equal before after)))
           (insert after))
         (setq emacs-everyplace-app app)
         (emacs-everyplace-mode 1)
         (when (bound-and-true-p evil-local-mode)
           (evil-insert-state))
         ;; macOS ignores Emacs activating itself from a hotkey, and
         ;; activation focuses the last used frame, so focus this one after.
         (emacs-everyplace--osascript
          (lambda (_) (select-frame-set-input-focus frame))
          "tell application id \"org.gnu.Emacs\" to activate")))
     "tell application \"System Events\""
     "set bid to bundle identifier of first process whose frontmost is true"
     "keystroke \"c\" using command down"
     "end tell"
     "delay 0.1"
     "return bid")))

(defun emacs-everyplace-finish (&optional markdown abort)
  "Paste the buffer into the app, as Markdown with MARKDOWN; not with ABORT."
  (interactive "P")
  (let ((app emacs-everyplace-app)
        (text (string-trim-right (buffer-string))))
    (unless abort
      (gui-set-selection 'CLIPBOARD
                         (if markdown (emacs-everyplace-org-to-gfm text) text)))
    (kill-buffer)
    (delete-frame)
    (emacs-everyplace--osascript
     nil
     (format "tell application id %S to activate" app)
     (unless abort "delay 0.2")
     (unless abort
       "tell application \"System Events\" to keystroke \"v\" using command down"))))

(provide 'emacs-everyplace)
;;; emacs-everyplace.el ends here
