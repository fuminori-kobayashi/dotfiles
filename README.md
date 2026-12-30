# 個人用設定ファイル

macOS、Linux、WSL (Ubuntu)、Windows の MSYS2 で使う。MSYS2 で使うときは [MSYS2.md](MSYS2.md) を参照。

| パス | 置き場所 | 内容 |
| --- | --- | --- |
| `.emacs.d/init.el` | `~/.emacs.d/init.el` | Emacs の設定 |
| `.tmux.conf` | `~/.tmux.conf` | tmux の設定 |
| `claude/` | `~/.local/bin/`、`~/.claude/` | Claude Code のプロンプトを Emacs で編集する設定（[README](claude/README.md)） |
| `windows/` | `~/.local/bin/` | WSL / MSYS2 の tmux でペインを移動したら IME を OFF にするツール（[README](windows/README.md)） |
| `javascript/` | 各プロジェクトのルート | ESLint / Prettier の設定の雛形（[README](javascript/README.md)） |

## 前提

- Emacs 27.2 以降。MELPA のパッケージ（`web-mode`、`flycheck`、`prettier-js`、`company`、`copilot` など）と ripgrep が要る。
  新しい PC では、最初の起動が `web-mode` が見つからないというエラーで止まる。`M-x package-refresh-contents`、`M-x package-install-selected-packages` でまとめて入れ、起動し直す。
- tmux 3.2 以降。prefix は `C-j`（下の表）。Linux (X11) ではマウス選択がクリップボードにコピーされない。
- Betterleaks 2.0 以降（pre-commit と commit-msg のフックで使う）。`brew install betterleaks` で入れる。
  Linux / WSL は [Homebrew on Linux](https://docs.brew.sh/Homebrew-on-Linux) を入れ、`brew shellenv` の行を `~/.bashrc` などに足して PATH を通しておく。

## tmux のキーバインド

標準から変えているもの。日本語入力のままでも移動できるように、移動は Ctrl を押したままのキーにしている。
ペインを移動すると、macOS では入力ソースが ABC に、WSL と MSYS2 では IME が OFF に、Linux (IBus + Mozc) では英字入力になる。

| キー | 動作 | 標準 |
| --- | --- | --- |
| `C-j` | prefix | `C-b` |
| `C-j C-o` | 次のペインへ移動 | `C-j o`（`C-o` は rotate-window） |
| `C-j C-n` | 次のウィンドウへ移動 | `C-j n` |
| `C-j C-l` | rotate-window（ペインの並びを回す） | `C-j C-o` |

API キーなどの秘密情報は `.env` や `*.local` に分ける（`.gitignore` で除外している）。
clone したら `git config core.hooksPath githooks` を実行し、コミット時に Betterleaks で機密情報を調べるフックを有効にする。

- `githooks/pre-commit`：コミットするファイルの変更を調べる。
- `githooks/commit-msg`：コミットメッセージを調べる（amend でメッセージだけを変えたときも）。pre-commit はメッセージを調べられず、履歴をまとめて調べる `betterleaks git` もメッセージは見ないため。
  `git commit -m` や `-F` では `#` の行もコミットに残るので、`#` の行も調べる（`git commit -v` で付く差分は除く）。
- `githooks/check-private-terms`：2 つのフックから呼ぶ。非公開のリポジトリの名前など、公開したくない語が、コミットメッセージや足した行、ファイルのパスにないかを調べる。
  語は、リポジトリの外の `~/.config/git-private-terms`（`$XDG_CONFIG_HOME` があればその下）に 1 行に 1 つ書く。一覧そのものを公開しないため。
  `#` で始まる行と空行は飛ばし、大文字小文字は問わない。ファイルがなければ調べない。
  今いるリポジトリ自身の名前（フォルダ名と origin の名前）は、一覧にあっても調べない（非公開のリポジトリでは、自分の名前を書けるように）。
  名前を書かずに中身を説明したものは見つけられない。

端末がない（Claude Code などのエージェント、エディタの git 連携など）ときは、pre-commit は Betterleaks のアップデートを確認せず、`betterleaks: [要対応]` と表示するだけにする（端末からコミットすれば聞かれる。それまでは、端末のないコミットのたびに表示される）。
エージェントへの指示は [AGENTS.md](AGENTS.md) に書いている。Claude Code では `.claude/hooks/guard-git-hooks.sh` が、フックを飛ばすコマンド（`--no-verify`、`git commit -n`、`core.hooksPath` の変更）を止める。
コマンドを簡単に字句解析して判定する（引用符で囲んだコミットメッセージや、ヒアドキュメントの中身では止めない。`bash -c` や `| bash` で実行するものは調べる）。jq か python3 が要る（どちらもないと、git を含むコマンドを止める）。

フックやガードを変えたら、テストを実行する（一時ディレクトリの中で動き、このリポジトリや `~/.config` は変えない）。

```sh
tests/guard-git-hooks.sh
tests/private-terms.sh
```
