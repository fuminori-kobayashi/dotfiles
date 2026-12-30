;;; init.el --- Emacs個人設定  -*- lexical-binding: t; -*-

;;; Commentary:

;;; Code:
;; ctrl-h で backspace
(global-set-key "\C-h" 'delete-backward-char)

;;; load-pathの追加関数
(defun add-to-load-path (&rest paths)
  (let (path)
    (dolist (path paths paths)
      (let ((default-directory (expand-file-name (concat user-emacs-directory path))))
        (add-to-list 'load-path default-directory)
        (if (fboundp 'normal-top-level-add-subdirs-to-load-path)
            (normal-top-level-add-subdirs-to-load-path))))))

(require 'package)
;; ;; MELPAを追加
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)

;; ;; MELPA-stableを追加
;; (add-to-list 'package-archives '("melpa-stable" . "https://stable.melpa.org/packages/") t)

;; ;; Marmaladeを追加
;; (add-to-list 'package-archives  '("marmalade" . "http://marmalade-repo.org/packages/") t)

;; ;; 初期化
(package-initialize)

;; 使うパッケージの一覧（package-selected-packages）。
;; 新しい PC では、下の require がパッケージ不足で止まっても M-x package-install-selected-packages で
;; まとめて入れられるように、require より前に置く。
(custom-set-variables
 ;; custom-set-variables was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 '(org-agenda-files nil)
 '(package-selected-packages
   '(add-node-modules-path company copilot diff-hl dumb-jump flycheck magit markdown-mode php-mode prettier-js rjsx-mode tide typescript-mode web-mode yaml-mode ztree)))
(custom-set-faces
 ;; custom-set-faces was added by Custom.
 ;; If you edit it by hand, you could mess it up, so be careful.
 ;; Your init file should contain only one such instance.
 ;; If there is more than one, they won't work right.
 )

;; load-pathに追加するフォルダ
;; 2つ以上指定する場合の形 -> (add-to-load-path "elisp" "xxx" "xxx")
;; $ mkdir ~/.emacs/elisp
;; (add-to-load-path "elisp")

;;; スタートアップ非表示
(setq inhibit-startup-screen t)

;;; toolbar/menubar
(tool-bar-mode 0)
(menu-bar-mode 0)


;;; ファイルのフルパスをタイトルバーに表示
(setq frame-title-format
      (format "%%f - Emacs@%s" (system-name)))

;;; Windows で英数に DejaVu Sans Mono、日本語にMeiryoを指定
;; (when (eq window-system 'w32)
;;   (set-face-attribute 'default nil
;;                       :family "DejaVu Sans Mono"
;;                       :height 100)
;;   (set-fontset-font nil 'japanese-jisx0208 (font-spec :family "Meiryo")))

;;; バックアップを残さない
(setq make-backup-files nil)

;;; 行番号表示
(global-display-line-numbers-mode t)

;; 行番号
(line-number-mode t)
;; 列番号
(column-number-mode t)

;;; 文字コード
(set-language-environment "Japanese")
(prefer-coding-system 'utf-8)
(set-default-coding-systems 'utf-8)
(setq locale-coding-system 'utf-8)
;;(setq file-name-coding-system 'sjis)

;;----------------
;; 括弧
;;----------------
;;; 括弧の範囲内を強調表示
(setq show-paren-delay 0)
(show-paren-mode t)
(setq show-paren-style 'expression)

;; 括弧の範囲色
(set-face-background 'show-paren-match "#5183b3")

;; かっこの自動補完
;;http://ergoemacs.org/emacs/emacs_insert_brackets_by_pair.html
(electric-pair-mode 1)

;; 左括弧の後に右括弧が入力されたときにカーソルを括弧の中に移動させるマイナーモード cursor-in-brackets.el
;; http://d.hatena.ne.jp/yascentur/20130526/1369550512
;; (when (require 'cursor-in-brackets nil t)
;;   (global-cursor-in-brackets-mode t))

;;----------------
;; インデント
;;----------------

;; タブにスペースを使用する
;; tab width
(setq-default indent-tabs-mode nil)
(setq-default tab-width 2)

;; javascript mode
(setq js-indent-level 4)


;;; 選択領域の色
(set-face-background 'region "#36f")


;;; 最近使ったファイルをメニューに表示
(recentf-mode 1)
(setq recentf-max-menu-items 10)
(setq recentf-max-saved-items 10)

;;通常のウィンドウ用の設定
(setq-default truncate-lines t)
;;ウィンドウを左右に分割したとき用の設定
(setq-default truncate-partial-width-windows nil)
;;; ツールバー非表示
;;(tool-bar-mode 0)

;; 画面の３分割
(defun split-window-vertically-n (num_wins)
  (interactive "p")
  (if (= num_wins 2)
      (split-window-vertically)
    (progn
      (split-window-vertically
       (- (window-height) (/ (window-height) num_wins)))
      (split-window-vertically-n (- num_wins 1)))))
(defun split-window-horizontally-n (num_wins)
  (interactive "p")
  (if (= num_wins 2)
      (split-window-horizontally)
    (progn
      (split-window-horizontally
       (- (window-width) (/ (window-width) num_wins)))
      (split-window-horizontally-n (- num_wins 1)))))
(global-set-key "\C-x@" '(lambda ()
                           (interactive)
                           (split-window-vertically-n 3)))
(global-set-key "\C-x#" '(lambda ()
                           (interactive)
                           (split-window-horizontally-n 3)))

;; 分割サイズ調整
(defvar my/window-resize-map
  (let ((map (make-sparse-keymap)))
    ;; (define-key map (kbd "<left>")  #'shrink-window-horizontally) ;; left
    ;; (define-key map (kbd "<right>") #'enlarge-window-horizontally) ;; right
    ;; (define-key map (kbd "<up>")    #'enlarge-window) ;; up
    ;; (define-key map (kbd "<down>")  #'shrink-window) ;; down
    (define-key map (kbd "C-b")  #'shrink-window-horizontally) ;; left
    (define-key map (kbd "C-f") #'enlarge-window-horizontally) ;; right
    (define-key map (kbd "C-p")    #'enlarge-window) ;; up
    (define-key map (kbd "C-n")  #'shrink-window) ;; down
    map))

(defun my/window-resize ()
  (interactive)
  (message "リサイズ: ←→↑↓ / 他のキーで終了")
  (set-transient-map my/window-resize-map t))

(global-set-key (kbd "C-c w") #'my/window-resize)

;; "<M-kanji> is undefined"を非表示
(global-set-key [M-kanji] 'ignore)

;;====================================
;;; 折り返し表示ON/OFF
;;====================================
(setq truncate-partial-width-windows nil)
;; 標準の toggle-truncate-lines を使う。
;; C-c C-l は markdown-mode のリンク挿入などメジャーモードが使うので、ユーザー用の C-c l にする。
(global-set-key (kbd "C-c l") #'toggle-truncate-lines) ; 折り返し表示ON/OFF

;;
;; Package setting
;;

;; 共通
;; add-node-modules-path
;; [install]
;; M-x package-install => add-node-modules-path

;; DEBUG
;; (setq add-node-modules-path-debug t)

;; `npm bin` は npm v9以降で廃止のため対策
;; https://github.com/codesuki/add-node-modules-path/issues/23#issuecomment-1312961383
(setq add-node-modules-path-command '("echo \"$(npm root)/.bin\""))

;;-------------------------
;; WEB mode --- http://web-mode.org/
;;
;; [install]
;; M-x package-install => web-mode
;;-------------------------
(require 'web-mode)
(add-to-list 'auto-mode-alist '("\\.html?\\'" . web-mode))
(add-to-list 'auto-mode-alist '("\\.css\\'"   . web-mode))
(add-to-list 'auto-mode-alist '(".*\\.tsx\\'" . web-mode))

(defun my-web-mode-hook ()
  "Hooks for Web mode."
  ;; HTML element offset indentation
  (setq web-mode-markup-indent-offset 2)
  ;; CSS offset indentation
  (setq web-mode-css-indent-offset 2)
  ;;Script/code offset indentation (for JavaScript, Java, PHP, Ruby, Go, VBScript, Python, etc.)
  (setq web-mode-code-indent-offset 4)
  ;;For <style> parts
  (setq web-mode-style-padding 2)
  ;;For <script> parts
  (setq web-mode-script-padding 4)
  ;;For multi-line blocks
  (setq web-mode-block-padding 0)

)
(add-hook 'web-mode-hook  'my-web-mode-hook)
(eval-after-load 'web-mode
  '(progn
     ;; for React With TypeScript
     (add-hook 'web-mode-hook #'setup-tide-mode)
     (add-hook 'web-mode-hook #'add-node-modules-path) ;; for flycheck
     (add-hook 'web-mode-hook #'prettier-js-mode)))

;;-------------------------------------
;; flycheck --- https://www.flycheck.org/en/latest/
;; 編集中のlintツール連携
;;
;; [install]
;; M-x package-list-package => flycheck
;;-------------------------------------
(require 'flycheck)
(add-hook 'after-init-hook #'global-flycheck-mode)

;; disable jshint since we prefer eslint checking
(setq-default flycheck-disabled-checkers
  (append flycheck-disabled-checkers
    '(javascript-jshint)))

;; disable json-jsonlist checking for json files
(setq-default flycheck-disabled-checkers
  (append flycheck-disabled-checkers
          '(json-jsonlist)))

;; customize flycheck temp file prefix
(setq-default flycheck-temp-prefix ".flycheck")

;; use html-tidy whth web-mode
;; http://www.html-tidy.org/
;; [install] http://binaries.html-tidy.org/
;; wget (rpm download url)
;; sudo rpm -ihv (downloaded rpm filename)
;; (flycheck-add-mode 'html-tidy 'web-mode)

;;-------------------------------------
;; Prettier --- https://github.com/prettier/prettier-emacs
;; script 整形
;;
;; [install]
;; shell) sudo npm install -g prettier
;; emacs) M-x package-install => prettier-js
;;-------------------------------------

(require 'prettier-js)
;; search for the local prettier executable in node_modules/.bin.
(setq prettier-js-use-modules-bin t)

;;-------------------------------------
;; company --- https://company-mode.github.io/
;; 補完
;;
;; [install]
;; M-x package-install => company
;;-------------------------------------
(require 'company)
(global-company-mode) ; 全バッファで有効にする
(setq company-idle-delay 0) ; デフォルトは0.5
(setq company-minimum-prefix-length 2) ; デフォルトは4
(setq company-selection-wrap-around t) ; 候補の一番下でさらに下に行こうとすると一番上に戻る

;;-------------------------------------
;; tide --- https://github.com/ananthakumaran/tide
;; typescript dev env
;;
;; [install]
;; M-x package-list-package => tide
;;-------------------------------------
;; MSYS2 では使わない。Node.js が Windows 版で MSYS2 形式のパス（/home/...）を読めず、
;; tsserver がファイルを開けないので、定義へのジャンプも補完も働かない（xref は dumb-jump を使う）。
;; tide（tsserver）は TypeScript のプロジェクトでだけ起動する。ほかのプロジェクトで .js や .php を開いても起動しない。
;; 判定にあてはまらないプロジェクトで使いたいときは M-x setup-tide-mode。
(defun my-project-uses-typescript-p ()
  "開いているファイルの上位に tsconfig.json か jsconfig.json があれば non-nil。"
  (let ((dir (or buffer-file-name default-directory)))
    (or (locate-dominating-file dir "tsconfig.json")
        (locate-dominating-file dir "jsconfig.json"))))

(defun setup-tide-mode ()
  (interactive)
  (unless (eq system-type 'cygwin)
    (when (or (called-interactively-p 'any) (my-project-uses-typescript-p))
      (tide-setup)
      (tide-hl-identifier-mode +1))
    (flycheck-mode +1)
    (setq flycheck-check-syntax-automatically '(save mode-enabled))
    (eldoc-mode +1)
    ;; company is an optional dependency. You have to
    ;; install it separately via package-install
    ;; `M-x package-install [ret] company`
    (company-mode +1)))

;; aligns annotation to the right hand side
(setq company-tooltip-align-annotations t)

;; formats the buffer before saving
;;(add-hook 'before-save-hook 'tide-format-before-save)
(add-hook 'typescript-mode-hook #'setup-tide-mode)

(eval-after-load 'typescript-mode
    '(progn
       (add-hook 'typescript-mode-hook #'add-node-modules-path) ;; for flycheck
       (add-hook 'typescript-mode-hook #'prettier-js-mode)))

;;
;;-------------------------------------
;; rjsx-mode
;; react
;;
;; [install]
;; M-x package-install => rjsx-mode
;;-------------------------------------

(add-to-list 'auto-mode-alist '(".*\\.js\\'" . rjsx-mode))
;;(add-to-list 'auto-mode-alist '(".*\\.tsx\\'" . rjsx-mode))
(add-to-list 'auto-mode-alist '("components\\/.*\\.js\\'" . rjsx-mode))
(add-to-list 'auto-mode-alist '("containers\\/.*\\.js\\'" . rjsx-mode))
(add-hook 'rjsx-mode-hook
          (lambda ()
            (setq indent-tabs-mode nil) ;;インデントはタブではなくスペース
            (setq-local js-indent-level 2) ;;スペースは２つ、デフォルトは4
            (setq js2-strict-missing-semi-warning nil))) ;;行末のセミコロンの警告はオフ

(with-eval-after-load 'rjsx-mode
  (define-key rjsx-mode-map "<" nil)
  (define-key rjsx-mode-map (kbd "C-d") nil)
  (define-key rjsx-mode-map ">" nil))

(eval-after-load 'rjsx-mode
  '(progn
     (add-hook 'rjsx-mode-hook #'add-node-modules-path) ;; for flycheck
     (add-hook 'rjsx-mode-hook #'prettier-js-mode)))

(add-hook 'rjsx-mode-hook
          (lambda ()
            (when (and buffer-file-name
                       (string-equal "js" (file-name-extension buffer-file-name)))
              (setup-tide-mode))))
;; configure jsx-tide checker to run after your default jsx checker
;;(flycheck-add-next-checker 'javascript-eslint 'jsx-tide 'append)


;;-------------------------------------
;; php-mode
;;
;; [install]
;; M-x package-list-packages => (select)php-mode
;;-------------------------------------
(add-hook 'php-mode-hook
  (lambda()
     (setq tab-width 4)
   ))
(add-to-list 'auto-mode-alist '(".*\\.php\\'" . php-mode))

;;-------------------------------------
;; dumb-jump
;;
;; [install]
;; M-x package-list-packages => (select)dumb-jump
;;-------------------------------------
(add-hook 'xref-backend-functions #'dumb-jump-xref-activate)
;; dumb-jump-go は廃止されたので、xref で定義へ飛ぶ（M-. と同じ。M-, で戻る）
(global-set-key (kbd "C-x j") #'xref-find-definitions)
;; 検索には ripgrep (rg) を使う。rg のインストールが必要
;; (macOS: brew install ripgrep / WSL(Ubuntu): sudo apt install ripgrep)
(setq dumb-jump-force-searcher 'rg)
;; MSYS2 の rg は Windows のプログラムで、結果を Windows 形式のパス（C:/...\...）で返し、dumb-jump がファイルを開けない。
;; 区切りを / にさせ（MSYS2 は引数の / を C:/msys64/ に変えるので // と書く）、パスを MSYS2 の形式に直してから読ませる。
;; （gnu-grep に切り替えると .gitignore も除外の指定も見ずに node_modules まで探し、Emacs が固まる）
(when (eq system-type 'cygwin)
  (with-eval-after-load 'dumb-jump
    (setq dumb-jump-rg-search-args (concat dumb-jump-rg-search-args " --path-separator //"))
    (advice-add 'dumb-jump-parse-rg-response :filter-args
                (lambda (args)
                  (cons (replace-regexp-in-string "^[A-Za-z]:/[^:\n]*"
                                                  #'cygwin-convert-file-name-from-windows
                                                  (car args) t t)
                        (cdr args))))))

(global-set-key (kbd "C-x g") 'grep-find)

;;-------------------------------------
;; copilot-mode
;; https://github.com/copilot-emacs/copilot.el
;; [install]
;; M-x package-list-packages => (select)copilot
;;-------------------------------------
(require 'copilot)
(define-key copilot-completion-map (kbd "TAB") 'copilot-accept-completion-by-word)
(define-key copilot-completion-map (kbd "<backtab>") 'copilot-accept-completion)

;; 当面使わないので自動では有効にしない（使うときは M-x copilot-mode）
;; (add-hook 'javascript-mode-hook 'copilot-mode)
;; (add-hook 'typescript-mode-hook 'copilot-mode)

;; -----------------------------
;; Auto-revert (auto-update buffers when files change)
;; -----------------------------
;; Enable global auto-revert so buffers reflect external file changes
(global-auto-revert-mode 1)                       ;; 全バッファで自動リバート有効
(setq auto-revert-verbose nil)                   ;; ステータスメッセージを抑制
(setq auto-revert-use-notify t)                  ;; inotify 等のファイル通知を利用（Linux）
(setq global-auto-revert-non-file-buffers t)     ;; dired 等も自動更新
(setq auto-revert-remote-files nil)              ;; TRAMP/リモートは無効（必要なら t に）

;; If you prefer auto-reloading tails (logs), use auto-revert-tail-mode on those buffers
;; e.g. (add-hook 'some-log-mode-hook 'auto-revert-tail-mode)

;; End Auto-revert settings

;;-------------------------------------
;; diff-hl --- https://github.com/dgutov/diff-hl
;; git の変更行を左端に色で表示（緑:追加 / 青:変更 / 赤:削除）
;;
;; [install]
;; M-x package-install => diff-hl
;;
;; C-x v [ / C-x v ] : 前 / 次の変更箇所へ移動
;; C-x v *           : カーソル位置の変更内容を表示
;; C-x v n           : カーソル位置の変更を元に戻す（revert hunk）
;;-------------------------------------
(require 'diff-hl)
(global-diff-hl-mode 1)
(diff-hl-flydiff-mode 1)                      ; 保存前の編集中にも表示を更新
(add-hook 'dired-mode-hook #'diff-hl-dired-mode) ; dired でも変更ファイルを表示
;; ターミナル（emacs -nw）では fringe が無いので margin に表示する
(unless (display-graphic-p)
  (diff-hl-margin-mode 1))
;; magit で commit / stage したら表示を更新する
(add-hook 'magit-pre-refresh-hook #'diff-hl-magit-pre-refresh)
(add-hook 'magit-post-refresh-hook #'diff-hl-magit-post-refresh)

;;; init.el ends here
