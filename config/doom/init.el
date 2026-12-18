;;; $DOOMDIR/init.el -*- lexical-binding: t; -*-
;; Minimal GUI Doom Emacs module list for Void Linux.
;; Run `doom sync` after changing enabled modules.

(doom! :completion
       (corfu +orderless)  ; minimal in-buffer completion
       vertico             ; vertical minibuffer completion + consult

       :ui
       hl-todo             ; subtle TODO/FIXME highlights
       modeline            ; compact status bar (icons disabled in config.el)
       ophints             ; brief flash on evil operations
       (popup +defaults)   ; disciplined popup windows
       vc-gutter           ; git diff markers in fringe
       workspaces          ; isolated workspaces (tab equivalent)

       :editor
       (evil +everywhere)  ; Vim modal bindings everywhere
       fold                ; code folding
       snippets            ; snippet expansion
       (whitespace +guess +trim) ; indent detection + trailing whitespace trim

       :emacs
       dired               ; file manager
       electric            ; smart indentation
       ibuffer             ; buffer list management
       undo                ; persistent undo
       vc                  ; built-in version control

       :term
       eshell              ; Emacs Lisp shell (SPC o e)
       vterm               ; native libvterm terminal (SPC o t)

       :checkers
       (syntax +flymake)   ; built-in Flymake (pairs directly with Eglot)

       :tools
       (eval +overlay)     ; inline code evaluation + REPLs
       lookup              ; jump to definition, references, docs
       (lsp +eglot)        ; built-in Eglot LSP client
       magit               ; Git interface (SPC g g)

       :lang
       (cc +lsp)           ; C / C++ via clangd
       emacs-lisp          ; Elisp editing and evaluation
       (go +lsp)           ; Go via gopls (+ ob-go for org-babel)
       (lua +lsp)          ; Lua via lua-language-server
       markdown            ; Markdown editing
       org                 ; Org-mode + Org-babel computing buffers
       (python +lsp)       ; Python via pyright-langserver
       (sh +lsp)           ; Shell via bash-language-server
       (yaml +lsp)         ; YAML via yaml-language-server

       :config
       (default +bindings +smartparens))

;; Set initial frame colors and strip GUI chrome before the first frame draws.
(let* ((theme-file (expand-file-name
                    "theme/current"
                    (or (getenv "XDG_CONFIG_HOME") "~/.config")))
       (mode (when (file-readable-p theme-file)
               (with-temp-buffer
                 (insert-file-contents theme-file)
                 (string-trim (buffer-string)))))
       (light-p (string= mode "light")))
  (add-to-list 'default-frame-alist
               `(background-color . ,(if light-p "#efefea" "#242424")))
  (add-to-list 'default-frame-alist
               `(foreground-color . ,(if light-p "#1a1a1a" "#e6e6e6")))
  (add-to-list 'default-frame-alist '(menu-bar-lines . 0))
  (add-to-list 'default-frame-alist '(tool-bar-lines . 0))
  (add-to-list 'default-frame-alist '(vertical-scroll-bars . nil))
  (add-to-list 'default-frame-alist '(horizontal-scroll-bars . nil))
  (add-to-list 'default-frame-alist '(internal-border-width . 8)))
