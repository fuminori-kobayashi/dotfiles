# エージェント (Claude Code、Codex など) への指示

## コミットと git のフック

このリポジトリは、コミットのたびに Betterleaks の検査をする（`git config core.hooksPath githooks`）。
`githooks/pre-commit` はコミットするファイルの変更を、`githooks/commit-msg` はコミットメッセージを調べる。

- フックを飛ばさない。`--no-verify`（`git commit -n`）や、`core.hooksPath` の変更・削除をしない。試しに作ったほかのリポジトリでも同じ。
  フックで止まったら、原因を直す。直せない・直してよいか分からないときは、ユーザーに伝えて判断を仰ぐ。
- コミットメッセージにも、パスワード、トークン、社内のホスト名やアカウント名など、公開できない情報を書かない。
- フックが `betterleaks: [要対応]`（端末がないので、アップデートを確認していない）を表示したら、ユーザーにそのまま伝える。
  端末からコミットするまでは、コミットのたびに表示されるので、同じ作業の中では 1 回伝えればよい。
  `brew upgrade` は、エージェントが自分で実行しない（リポジトリの外の、PC 全体を変えるため）。

Claude Code では、`.claude/settings.json` のフック（`.claude/hooks/guard-git-hooks.sh`）が、Bash・Monitor・PowerShell のツールで、フックを飛ばすコマンドを止める。
文字列での判定なので、わざと書き方を変えれば通ってしまう。ガードを避ける書き方をしない。
