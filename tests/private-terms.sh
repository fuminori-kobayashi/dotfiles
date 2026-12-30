#!/usr/bin/env bash
# githooks/check-private-terms と commit-msg のテスト。一時ディレクトリに作ったリポジトリで動かす。
# Betterleaks は、何も見つけない偽物に置き換える (ここで調べるのは、公開したくない語の検査だけ)。

hooks=$(cd "$(dirname "$0")/.." && pwd)/githooks
tmp=$(mktemp -d "${TMPDIR:-/tmp}/private-terms-test.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
total=0 failed=0

# check <期待: ok か ng> <説明> <コマンド...>
check() {
  local want=$1 name=$2 got=ok
  shift 2
  "$@" >"$tmp/out" 2>&1 || got=ng
  total=$((total + 1))
  if [ "$got" != "$want" ]; then
    failed=$((failed + 1))
    echo "NG ($got、期待は $want): $name"
    cat "$tmp/out"
  fi
}

mkdir "$tmp/bin" "$tmp/hooks" "$tmp/repo"
printf '#!/bin/sh\ncat >/dev/null\n' >"$tmp/bin/betterleaks"
printf '#!/bin/sh\n{ cat "$MSG"; cat "$1"; } >"$1.new" && mv "$1.new" "$1"\n' >"$tmp/bin/editor"
chmod +x "$tmp/bin/betterleaks" "$tmp/bin/editor"
# pre-commit は Homebrew の確認をするので入れない
cp "$hooks/commit-msg" "$hooks/check-private-terms" "$tmp/hooks/"

export PATH="$tmp/bin:$PATH" MSG="$tmp/msg"
export GIT_PRIVATE_TERMS_FILE="$tmp/terms"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_EDITOR
printf '# comment\n\nSecretProj\n' >"$GIT_PRIVATE_TERMS_FILE"
cd "$tmp/repo" || exit 1
git init -q .
git config core.hooksPath "$tmp/hooks"

staged() {
  printf '%s\n' "$1" >a.txt
  git add a.txt
  "$hooks/check-private-terms" staged
}
commit_file() { git commit -q --allow-empty -F "$MSG"; }
commit_editor() { GIT_EDITOR="$tmp/bin/editor" git commit -q --allow-empty "$@"; }

# --- ステージした変更 ---
check ok "語がない" staged 'hello'
check ng "語がある (大文字小文字は問わない)" staged 'use secretproj'
check ng "++ で始まる行" staged '++ secretproj'
check ng "++ b/ で始まる行" staged '++ b/secretproj'
staged 'hello' >/dev/null
echo x >secretproj.txt && git add secretproj.txt
check ng "ファイルのパス" "$hooks/check-private-terms" staged
git rm -q --cached secretproj.txt && rm secretproj.txt

# --- コミットメッセージ ---
cut='# ------------------------ >8 ------------------------'
echo 'fix' >"$MSG"
check ok "メッセージに語がない" commit_file
echo 'fix secretproj' >"$MSG"
check ng "メッセージに語がある" commit_file
printf 'fix\n\n%s\nsecretproj\n' "$cut" >"$MSG"
check ng "-F で、切り取り線の後ろに語がある (コミットに残る)" commit_file

echo 'use secretproj' >a.txt && git add a.txt
echo 'fix' >"$MSG"
check ok "commit -v の差分は調べない (コミットに残らない)" commit_editor -v
echo 'fix secretproj' >"$MSG"
check ng "commit -v でも、メッセージは調べる" commit_editor -v

echo "private-terms: $total 件中 $failed 件失敗"
[ "$failed" -eq 0 ]
