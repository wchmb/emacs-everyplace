# emacs-everyplace

Edit the text field of any app in an Emacs frame. **macOS only.**

## Why

While fixing [emacs-everywhere](https://github.com/tecosaur/emacs-everywhere) on macOS (its compiled AppleScript helpers no longer run, see [#112](https://github.com/tecosaur/emacs-everywhere/issues/112)), I found it runs about eight `osascript` calls per edit, waits on each one, and writes temporary files. emacs-everyplace makes three `osascript` calls, never waits on them, and writes no files.

## Install

Requires the Emacs server (`M-x server-start`), Accessibility permission for Emacs (System Settings > Privacy & Security > Accessibility), and `pandoc` for Markdown output.

```elisp
(use-package emacs-everyplace
  :load-path "~/git/emacs-everyplace"
  :commands emacs-everyplace)
```

Bind a global hotkey to `emacsclient --eval "(emacs-everyplace)"`, for example in skhd:

```
rcmd - e : emacsclient --eval "(emacs-everyplace)"
```

## Use

Select text in any app (optional) and press the hotkey. The text opens in an Org buffer.

| Key | Action |
|---|---|
| `C-c C-c` | Paste back into the app |
| `C-u C-c C-c` | Paste back as GitHub-flavoured Markdown |
| `C-c C-k` | Return to the app without pasting |

If your window manager moves new Emacs frames to another desktop, exempt the frame titled `Emacs Everyplace`, or the paste goes nowhere.
