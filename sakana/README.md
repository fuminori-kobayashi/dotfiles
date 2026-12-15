# Sakana Code CLI の設定

Sakana Code CLI (`sakana`) でプロンプトを入力中に `C-g` を押すと、`$VISUAL` / `$EDITOR` のエディタで下書きを編集できる。
[Claude Code の設定](../claude/README.md) で使っている `claude-notepad` をそのまま指定すると、
tmux のフローティングペインで `emacs -nw` が開き、編集した内容がプロンプトに戻る。

- `C-g` は Emacs の `C-g` ではなく、Sakana Code がプロンプトの編集に割り当てているキー。
- `/edit` でも同じエディタが開く。`/edit 下書き` のように引数を渡すと、その文字列を入れた状態から編集できる。

## 前提

- tmux 3.8 以降（フローティングペインを使う）
- `claude-notepad` を `~/.local/bin/claude-notepad` に置いてある（[claude/README.md](../claude/README.md)）
- GNU Emacs（`emacs` が PATH にあること）
- Sakana Code CLI（`sakana`）。macOS と Linux 向けで、MSYS2 版はない

## 設定方法

Sakana Code には、Claude Code の `settings.json` のようにアプリ単位で環境変数を決める方法がない。
`~/.sakana/config.toml` にもエディタの項目はないので、シェルの環境変数で渡す。
普段のシェルの `$EDITOR` / `$VISUAL` を変えたくないときは、`~/.bashrc` などで関数にする。

```sh
sakana() {
  VISUAL=$HOME/.local/bin/claude-notepad \
  EDITOR=$HOME/.local/bin/claude-notepad \
    command sakana "$@"
}
```

`command` を付けないと、この関数が自分自身を呼び続ける。

- `VISUAL` がなければ `EDITOR`、どちらもなければ `vi` が使われる。
- `VISUAL` には引数も書ける（`emacsclient -nw` など）。Sakana Code は `sh -c` 経由で起動し、
  コマンドの後ろに一時ファイルのパスを付ける。

## 使い方

1. プロンプトを入力しているときに `C-g` を押す（または `/edit` を実行する）。
2. 枠の上に ` Claude prompt (<ペイン番号>) ` と出たフローティングペインで、Emacs が開く。
3. 編集して保存し、`C-x C-c` で Emacs を終了すると、内容が下書きに戻る。

- 保存せずに終了すると、下書きは元のまま。
- 枠の `[x]` などでペインごと閉じても、Sakana Code は固まらずに戻る（中の Emacs は止める）。
- Emacs を開いている間は、Sakana Code の入力欄とフッターが消え、エディタが終わるまで戻らない。
  後ろの画面（会話）は残る。

## 入力欄で Emacs のキーバインドを使う（任意）

Sakana Code の入力欄は Emacs ではないので、`C-f` / `C-b` / `C-p` / `C-n` / `C-h` は使えない。
tmux のキー割り当てで、前面が `sakana` のときだけ矢印や Backspace に置き換えられる。
リポジトリの [.tmux.conf](../.tmux.conf) に入れてある（tmux の中だけで効く）。

```tmux
bind -n C-f if-shell -F '#{==:#{pane_current_command},sakana}' 'send-keys Right'  'send-keys C-f'
bind -n C-b if-shell -F '#{==:#{pane_current_command},sakana}' 'send-keys Left'   'send-keys C-b'
bind -n C-p if-shell -F '#{==:#{pane_current_command},sakana}' 'send-keys Up'     'send-keys C-p'
bind -n C-n if-shell -F '#{==:#{pane_current_command},sakana}' 'send-keys Down'   'send-keys C-n'
bind -n C-h if-shell -F '#{==:#{pane_current_command},sakana}' 'send-keys BSpace' 'send-keys C-h'
```

- 前面のプロセス名が `sakana` のときだけ変換し、それ以外は元のキーをそのまま送る。
  Emacs のフローティングペイン（前面は `emacs`）やシェルでは、今までどおりに動く。
- `C-p` / `C-n` は Sakana Code の `↑` / `↓` の動きになる。複数行の下書きでは行移動、
  端では履歴の前後になる（Emacs の `C-p` / `C-n` とは少し違う）。
- `C-b` は tmux の既定の prefix とぶつかる。この設定は prefix を `C-j` にしているので空いている。
  prefix を `C-b` に戻すときは、`C-b` の行を消す。
- 設定を変えたら `tmux source ~/.tmux.conf` で反映する。

## Claude Code との違い

- キーは `C-g`（Claude Code は `C-x C-e`）。
- エディタのコマンド名に `notepad` を含める必要はない。Sakana Code は GUI エディタかどうかを判定しないので、
  `claude-notepad` の名前はそのまま使える。
- 編集中にフッターの案内（Claude Code の `Save and close editor to continue...`）は出ない。
- エディタが 0 以外の終了コードで終わると、`· Editor exited with exit status: <コード> — the draft is unchanged`
  と出て、下書きは変わらない。
- tmux の外では、`claude-notepad` が `emacs -nw` をそのまま開く。Sakana Code はエディタの標準出力を
  端末につながないが、Emacs は自分で `/dev/tty` を開くので、ラッパーなしでも編集できる
  （フローティングペインにしたいときだけ `claude-notepad` を使う）。
- Windows / MSYS2 では使えない。`claude-notepad.cmd` は要らない。
- `sakana exec` / `sakana -p` は TUI ではないので、この編集は使えない。

## 補足

- 下書きは一時ファイル（`/tmp/sakana-prompt-<番号>-<乱数>.md`）に書かれ、エディタのカレントディレクトリは
  ワークスペースになる。
- `sakana` 0.2.1 で確認した。`C-g` は `/help` のキーバインド一覧にも出ている。
