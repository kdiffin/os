;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-
;; Minimal GUI Doom Emacs configuration matching the Void Linux desktop.

;; Keep Emacs custom-set-variables out of the tracked dotfiles directory.
(setq custom-file (expand-file-name "custom.el" doom-cache-dir))

;; ---------------------------------------------------------------------------
;; Fonts (matching Ghostty: DejaVu Sans Mono 10pt)
;; ---------------------------------------------------------------------------
(setq doom-font (font-spec :family "DejaVu Sans Mono" :size 10.0)
      doom-variable-pitch-font (font-spec :family "DejaVu Sans" :size 10.0)
      doom-serif-font (font-spec :family "DejaVu Serif" :size 10.0))

;; ---------------------------------------------------------------------------
;; Theme synced with os theme (~/.config/theme/current)
;; ---------------------------------------------------------------------------
(defun void/read-os-theme-name ()
  "Read active theme mode from ~/.config/theme/current (\"dark\" or \"light\")."
  (let ((theme-file (expand-file-name
                     "theme/current"
                     (or (getenv "XDG_CONFIG_HOME") "~/.config"))))
    (if (and (file-readable-p theme-file)
             (string= (with-temp-buffer
                        (insert-file-contents theme-file)
                        (string-trim (buffer-string)))
                      "light"))
        "light"
      "dark")))

(defun void/theme-symbol (&optional mode)
  "Map theme MODE (\"light\" or \"dark\") to custom theme symbol."
  (if (string= (or mode (void/read-os-theme-name)) "light")
      'void-light
    'void-dark))

(defun void/apply-theme (&optional mode)
  "Apply void-dark or void-light theme live across all frames.
Called interactively or from `os theme' via `emacsclient -e'."
  (interactive)
  (let* ((resolved (or mode (void/read-os-theme-name)))
         (theme (void/theme-symbol resolved))
         (bg (if (eq theme 'void-light) "#efefea" "#242424"))
         (fg (if (eq theme 'void-light) "#1a1a1a" "#e6e6e6")))
    (mapc #'disable-theme custom-enabled-themes)
    (setq doom-theme theme)
    (load-theme theme t)
    (setf (alist-get 'background-color default-frame-alist) bg
          (alist-get 'foreground-color default-frame-alist) fg)
    (dolist (frame (frame-list))
      (when (display-graphic-p frame)
        (set-frame-parameter frame 'background-color bg)
        (set-frame-parameter frame 'foreground-color fg)))
    theme))

(setq doom-theme (void/theme-symbol))

;; Start an Emacs server in GUI sessions so `os theme' and `emacsclient' work.
(add-hook 'after-init-hook
          (defun void/start-server-h ()
            (unless noninteractive
              (require 'server)
              (unless (server-running-p)
                (server-start)))))

;; ---------------------------------------------------------------------------
;; Minimal GUI & Zero-Bloat Chrome
;; ---------------------------------------------------------------------------
(when (fboundp 'menu-bar-mode) (menu-bar-mode -1))
(when (fboundp 'tool-bar-mode) (tool-bar-mode -1))
(when (fboundp 'scroll-bar-mode) (scroll-bar-mode -1))
(when (fboundp 'tooltip-mode) (tooltip-mode -1))
(blink-cursor-mode -1)
(when (fboundp 'set-fringe-mode) (set-fringe-mode 4))

(setq frame-title-format '("%b — Emacs")
      inhibit-startup-screen t
      inhibit-startup-echo-area-message user-login-name
      initial-scratch-message nil
      confirm-kill-emacs nil
      ring-bell-function #'ignore
      use-dialog-box nil
      use-file-dialog nil
      window-divider-default-right-width 1
      window-divider-default-bottom-width 1
      window-divider-default-places t
      display-line-numbers-type 'relative)

(window-divider-mode 1)
(global-hl-line-mode -1)
(setq-default truncate-lines t)

;; ---------------------------------------------------------------------------
;; Fast Scrolling & Low-Latency Redisplay
;; ---------------------------------------------------------------------------
(setq scroll-margin 4
      hscroll-margin 8
      scroll-step 1
      scroll-conservatively 101
      scroll-preserve-screen-position t
      fast-but-imprecise-scrolling t
      auto-window-vscroll nil
      redisplay-skip-fontification-on-input t
      mouse-wheel-scroll-amount '(3 ((shift) . 1))
      mouse-wheel-progressive-speed nil
      mouse-wheel-follow-mouse t
      pixel-scroll-precision-use-momentum nil
      pixel-scroll-precision-interpolate-page nil)

(when (and (display-graphic-p) (fboundp 'pixel-scroll-precision-mode))
  (pixel-scroll-precision-mode 1))

;; ---------------------------------------------------------------------------
;; Modeline (crisp text-only, no Nerd Font dependency)
;; ---------------------------------------------------------------------------
(after! doom-modeline
  (setq doom-modeline-height 22
        doom-modeline-bar-width 2
        doom-modeline-hud nil
        doom-modeline-icon nil
        doom-modeline-major-mode-icon nil
        doom-modeline-buffer-state-icon nil
        doom-modeline-buffer-modification-icon nil
        doom-modeline-modal t
        doom-modeline-modal-icon nil
        doom-modeline-buffer-encoding 'nondefault
        doom-modeline-vcs-max-length 24
        doom-modeline-env-version nil))

;; ---------------------------------------------------------------------------
;; Completion (Corfu)
;; ---------------------------------------------------------------------------
(after! corfu
  (setq corfu-auto t
        corfu-auto-delay 0.15
        corfu-auto-prefix 2
        corfu-cycle t
        corfu-preselect 'prompt
        corfu-quit-no-match 'separator))

;; ---------------------------------------------------------------------------
;; Org-mode & Org-babel Computing Buffers
;; ---------------------------------------------------------------------------
(setq org-directory "~/org/")

(after! org
  (setq org-hide-emphasis-markers t
        org-startup-indented t
        org-startup-folded 'showeverything
        org-ellipsis " ..."
        org-src-fontify-natively t
        org-src-tab-acts-natively t
        org-src-preserve-indentation t
        org-edit-src-content-indentation 0
        org-confirm-babel-evaluate nil
        org-babel-python-command "python3")

  (let ((langs '((shell . t)
                 (python . t)
                 (C . t)
                 (emacs-lisp . t))))
    (when (locate-library "ob-go")
      (push '(go . t) langs))
    (org-babel-do-load-languages 'org-babel-load-languages langs)))

;; ---------------------------------------------------------------------------
;; Native LSP via Eglot (wired to system Void packages)
;; ---------------------------------------------------------------------------
(after! eglot
  (setq eglot-autoshutdown t
        eglot-sync-connect nil
        eglot-extend-to-xref t
        eglot-events-buffer-config '(:size 0 :format full))

  (dolist (entry
           '(((go-mode go-ts-mode) . ("gopls"))
             ((c-mode c-ts-mode c++-mode c++-ts-mode)
              . ("clangd" "--background-index" "--clang-tidy"))
             ((python-mode python-ts-mode)
              . ("pyright-langserver" "--stdio"))
             ((yaml-mode yaml-ts-mode)
              . ("yaml-language-server" "--stdio"))
             ((sh-mode bash-ts-mode)
              . ("bash-language-server" "start"))
             ((lua-mode lua-ts-mode)
              . ("lua-language-server"))))
    (add-to-list 'eglot-server-programs entry)))

;; ---------------------------------------------------------------------------
;; Terminal (vterm + eshell)
;; ---------------------------------------------------------------------------
(after! vterm
  (setq vterm-shell "/bin/bash"
        vterm-always-compile-module t
        vterm-max-scrollback 5000
        vterm-kill-buffer-on-exit t))

(after! eshell
  (setq eshell-scroll-to-bottom-on-input 'this
        eshell-history-size 5000))
