;;; init.el -*- lexical-binding: t; -*-

;; Username setup
(setq user-full-name "Joshua Blais"
      user-mail-address "josh@joshblais.com")
(setq auth-sources '("~/.authinfo.gpg")
      auth-source-cache-expiry nil)
(auth-source-pass-enable)

;; Elpaca bootstrap
(defvar elpaca-installer-version 0.12)
(defvar elpaca-directory (expand-file-name "elpaca/" user-emacs-directory))
(defvar elpaca-builds-directory (expand-file-name "builds/" elpaca-directory))
(defvar elpaca-sources-directory (expand-file-name "sources/" elpaca-directory))
(defvar elpaca-order '(elpaca :repo "https://github.com/progfolio/elpaca.git"
                              :ref nil :depth 1 :inherit ignore
                              :files (:defaults "elpaca-test.el" (:exclude "extensions"))
                              :build (:not elpaca-activate)))

;; Cold-install hardening.
;; 1. Cap how many packages build at once.  Without a cap, a fresh machine
;;    starts a git clone for every package at the same moment.
(setq elpaca-queue-limit 8)
;; 2. Shallow clones instead of Elpaca's default treeless ones.  A treeless
;;    clone downloads the files in a separate fetch during checkout.  When
;;    that fetch fails, git keeps a .git-only folder, Elpaca's retry skips it
;;    and crashes on (processp nil), and every later start treats the empty
;;    folder as installed.  --depth 1 is a single fetch: it succeeds, or git
;;    removes the folder.  `elpaca-order-defaults' is a defvar holding
;;    :type/:protocol/:inherit too, so change it only after elpaca.el loads.
(with-eval-after-load 'elpaca
  (setq elpaca-order-defaults (plist-put elpaca-order-defaults :depth 1)))

(let* ((repo  (expand-file-name "elpaca/" elpaca-sources-directory))
       (build (expand-file-name "elpaca/" elpaca-builds-directory))
       (order (cdr elpaca-order))
       (default-directory repo))
  (add-to-list 'load-path (if (file-exists-p build) build repo))
  (unless (file-exists-p repo)
    (make-directory repo t)
    (when (<= emacs-major-version 28) (require 'subr-x))
    (condition-case-unless-debug err
        (if-let* ((buffer (pop-to-buffer-same-window "*elpaca-bootstrap*"))
                  ((zerop (apply #'call-process `("git" nil ,buffer t "clone"
                                                  ,@(when-let* ((depth (plist-get order :depth)))
                                                      (list (format "--depth=%d" depth) "--no-single-branch"))
                                                  ,(plist-get order :repo) ,repo))))
                  ((zerop (call-process "git" nil buffer t "checkout"
                                        (or (plist-get order :ref) "--"))))
                  (emacs (concat invocation-directory invocation-name))
                  ((zerop (call-process emacs nil buffer nil "-Q" "-L" "." "--batch"
                                        "--eval" "(byte-recompile-directory \".\" 0 'force)")))
                  ((require 'elpaca))
                  ((elpaca-generate-autoloads "elpaca" repo)))
            (progn (message "%s" (buffer-string)) (kill-buffer buffer))
          (error "%s" (with-current-buffer buffer (buffer-string))))
      ((error) (warn "%s" err) (delete-directory repo 'recursive))))
  (unless (require 'elpaca-autoloads nil t)
    (require 'elpaca)
    (elpaca-generate-autoloads "elpaca" repo)
    (let ((load-source-file-function nil)) (load "./elpaca-autoloads"))))
(add-hook 'after-init-hook #'elpaca-process-queues)
(elpaca `(,@elpaca-order))

(elpaca elpaca-use-package
  (elpaca-use-package-mode))

(use-package transient  :ensure t)
(use-package nerd-icons :ensure t)
(elpaca-wait)

(setq use-package-always-defer t
      use-package-always-ensure t
      ;; Testing for package timing
      ;; use-package-compute-statistics t
      use-package-expand-minimally t)

;; no-littering must run before anything writes files
(setq custom-file (expand-file-name "etc/custom.el" user-emacs-directory))

(with-eval-after-load 'bookmark
  (setq bookmark-default-file (expand-file-name "bookmarks" user-emacs-directory)))

;; Force save frequently so you can see if it's working
(setq bookmark-save-flag 1)

(use-package no-littering
  :demand t
  :init
  (setq no-littering-etc-directory (expand-file-name "etc/" user-emacs-directory)
        no-littering-var-directory  "~/.local/share/emacs/")
  :config
  (setq auto-save-file-name-transforms
        `((".*" ,(no-littering-expand-var-file-name "auto-save/") t))))

(elpaca-wait)

(when (file-exists-p custom-file)
  (load custom-file))

;; GC
;; (use-package gcmh
;;   :defer 1
;;   :config
;;   (setq gcmh-idle-delay 5
;;         gcmh-high-cons-threshold (* 16 1024 1024))
;;   (gcmh-mode 1))

;; Sane defaults
(setq-default
 delete-by-moving-to-trash t
 window-combination-resize t
 ;; Set global kill-ring
 save-interprogram-paste-before-kill t
 x-stretch-cursor t)

(setq
 undo-limit 80000000
 scroll-margin 2
 scroll-conservatively 101
 mouse-wheel-scroll-amount '(2 ((shift) . 5))
 mouse-wheel-progressive-speed nil
 confirm-kill-emacs 'yes-or-no-p
 make-backup-files nil
 create-lockfiles nil
 initial-scratch-message nil
 use-short-answers t
 truncate-string-ellipsis " ")

(electric-pair-mode 1)
(save-place-mode 1)
(setq save-place-limit 400)
(savehist-mode 1)
(recentf-mode 1)
(global-hl-line-mode 1)
(show-paren-mode 1)
(column-number-mode 1)
(delete-selection-mode 1)
(global-auto-revert-mode 1)
(setq show-paren-delay 0
      auto-revert-verbose nil)

(setq auto-save-default t
      auto-save-interval 300
      auto-save-timeout 30)

(setq-default cursor-type 'bar)
(setq blink-cursor-blinks 0)

(use-package savehist
  :ensure nil
  :config
  (setq history-length 1000
        history-delete-duplicates t
        savehist-save-minibuffer-history t)
  (dolist (var '(extended-command-history
                 search-ring
                 regexp-search-ring
                 consult--buffer-history
                 recentf-list))
    (add-to-list 'savehist-additional-variables var)))

(elpaca-wait)

;; UI
(add-to-list 'custom-theme-load-path
             (expand-file-name "themes/" user-emacs-directory))

(use-package doom-themes
  :demand t
  :config
  (load-theme 'compline t))

(defun my/set-theme (variant)
  (mapc #'disable-theme custom-enabled-themes)
  (if (string= variant "dark")
      (load-theme 'compline t)
    (load-theme 'lauds t)))

(defun my/set-hl-line-face (&rest _)
  (let ((bg (if (eq (frame-parameter nil 'background-mode) 'dark)
                "#22262b"
              "#e0dcd4")))
    (when (facep 'hl-line)
      (set-face-attribute 'hl-line nil
                          :background bg
                          :foreground 'unspecified
                          :extend t))
    (when (facep 'dirvish-hl-line)
      (set-face-attribute 'dirvish-hl-line nil
                          :background bg
                          :foreground 'unspecified
                          :extend t))
    (when (facep 'dirvish-hl-line-inactive)
      (set-face-attribute 'dirvish-hl-line-inactive nil
                          :background bg
                          :foreground 'unspecified
                          :extend t))))

(add-hook 'enable-theme-functions #'my/set-hl-line-face)
(add-hook 'hl-line-mode-hook #'my/set-hl-line-face)

(setq epg-pinentry-mode 'loopback)

(use-package which-key
  :ensure nil
  :demand t
  :config
  (setq which-key-idle-delay 0.1)
  (which-key-mode 1))

(setq isearch-allow-motion t
      isearch-motion-changes-direction t)

(use-package recentf
  :ensure nil
  :config
  (setq recentf-max-menu-items 25
        recentf-max-saved-items 100)
  (dolist (path '("\\.git/" "/tmp/" "/nix/store/"))
    (add-to-list 'recentf-exclude path))
  (add-to-list 'recentf-exclude (recentf-expand-file-name no-littering-var-directory))
  (add-to-list 'recentf-exclude (recentf-expand-file-name no-littering-etc-directory))
  (add-hook 'kill-emacs-hook #'recentf-cleanup -90))

;; Make sure direnv sees treesitter grammars
(defun jb/treesit-ensure-direnv-path (&rest _)
  (when-let* ((root (locate-dominating-file
                     (or buffer-file-name default-directory) ".envrc"))
              (dir (expand-file-name ".direnv/profile/lib/tree-sitter/"
                                     (expand-file-name root))))   ; <- expand the tilde
    (when (file-directory-p dir)
      (add-to-list 'treesit-extra-load-path dir))))

(advice-add 'treesit-ready-p :before #'jb/treesit-ensure-direnv-path)

;; TESTING
;; (defvar studium--require-times nil)

;; (define-advice require (:around (fn feature &rest args) studium-time)
;;   (if (featurep feature)
;;       (apply fn feature args)
;;     (let ((t0 (current-time)))
;;       (prog1 (apply fn feature args)
;;         (push (cons feature (float-time (time-since t0)))
;;               studium--require-times)))))

;; (defun studium-require-report ()
;;   (interactive)
;;   (advice-remove 'require #'require@studium-time)
;;   (with-current-buffer (get-buffer-create "*require-times*")
;;     (erase-buffer)
;;     (dolist (e (seq-take (sort studium--require-times
;;                                (lambda (a b) (> (cdr a) (cdr b))))
;;                          30))
;;       (insert (format "%8.1f ms  %s\n" (* 1000 (cdr e)) (car e))))
;;     (display-buffer (current-buffer))))

;; Modules
(add-to-list 'load-path (expand-file-name "lisp/" user-emacs-directory))
(add-to-list 'load-path (expand-file-name "lisp/custom/" user-emacs-directory))

(require 'studium-keys)
(require 'dashboard)
(require 'magit-config)
(require 'mail)
(require 'move-text-config)
(require 'flash-config)
(require 'pass-config)
(require 'org-caldav-config)
(require 'development)
(require 'ledger-config)
;; Not working:
;; (require 'filechooser-config)
(require 'grammars)
(require 'jb-guix)
(require 'modeline)
(require 'editing)
(require 'tabs)
;; (require 'llms)
(require 'completion)
(require 'test-runner)
;; (require 'persist)
(require 'dired-config)
(require 'jabber-config)
(require 'ghostel-config)
(require 'elfeed-config)
(require 'reading)
(require 'emms-config)
(require 'erc-config)
(require 'browser)
(require 'writing)
(require 'spelling)
(require 'workspaces)
;; (require 'roam-everywhere)
(require 'elpher-config)
(require 'ediff-config)
(require 'tramp-config)
(require 'gnus-config)
(require 'tools)
(require 'org-config)
(require 'org-roam-config)
(require 'agenda-custom)
;; Custom
(require 'jitsi-meeting)
(require 'download-media)
(require 'universal-launcher)
(require 'jb-0x0)
(require 'jb-clipboard-manager)
;; (require 'pomodoro)
(require 'crm-config)
(require 'posse-social)
(require 'done-refile)
(require 'create-daily)
(require 'nm)

(use-package post-to-blog
  :ensure nil
  :commands (publish-post-to-astro))

(use-package roam-everywhere
  :ensure nil                       ; local file: don't let Elpaca fetch it
  :commands (jb/roam-capture-everywhere))

(use-package pomodoro
  :ensure nil
  :commands (pomodoro-start pomodoro-stop)
  :bind (("C-c P"   . pomodoro-toggle)
         ("C-c p g" . pomodoro-goto)
         ("C-c p d" . pomodoro-task-done)
         ("C-c p s" . pomodoro-status)
         ("C-c p p" . pomodoro-pause-toggle)))

(put 'narrow-to-region 'disabled nil)
(put 'upcase-region 'disabled nil)
