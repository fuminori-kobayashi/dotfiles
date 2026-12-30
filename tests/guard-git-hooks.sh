#!/usr/bin/env bash
# .claude/hooks/guard-git-hooks.sh のテスト。コマンドを渡して、止めるか通すかだけを調べる (コマンドは実行しない)。
# 要: python3 (コマンドを JSON にするため)

guard=$(cd "$(dirname "$0")/.." && pwd)/.claude/hooks/guard-git-hooks.sh
total=0 failed=0

# check <期待する終了コード> <コマンド>
check() {
  local rc
  python3 -I -c 'import json,sys
print(json.dumps({"tool_input": {"command": sys.argv[1]}}))' "$2" | "$guard" >/dev/null 2>&1
  rc=$?
  total=$((total + 1))
  if [ "$rc" -ne "$1" ]; then
    failed=$((failed + 1))
    printf 'NG (終了コード %s、期待は %s): %s\n' "$rc" "$1" "$2"
  fi
}
blocks() { check 2 "$1"; }
passes() { check 0 "$1"; }

# --- 止める ---
blocks 'git commit -n -m x'
blocks 'git commit -anm x'
blocks 'git commit --no-verify -m x'
blocks 'git push --no-verify'
blocks 'cd /x && /usr/bin/git commit -n'
blocks 'sudo -u me git commit -n'
blocks 'if true; then git commit -n -m x; fi'
blocks 'git -C "/a b/c" commit -n -m x'
blocks $'git commit -m x \\\n  -n'
blocks 'echo "$(git commit -n -m x)"'
blocks 'echo `git commit -n -m x`'
blocks 'echo ok; git commit -n -m x'
# core.hooksPath
blocks 'git -c core.hooksPath=/dev/null commit -m x'
blocks 'git config core.hooksPath /x'
blocks 'git config --global CORE.HOOKSPATH githooks'
blocks 'git config --unset core.hooksPath'
blocks 'git config unset core.hooksPath'
blocks 'GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/x git commit -m x'
blocks 'export GIT_CONFIG_KEY_0=core.hookspath'
blocks "env GIT_CONFIG_PARAMETERS=\"'core.hooksPath=/x'\" git commit -m x"
# シェルに渡す文字列
blocks "bash -c 'git commit -n -m x'"
blocks 'sh -c "git commit --no-verify -m x"'
blocks 'bash -lc "cd /x && git commit -m \"a b\" -n"'
blocks "/bin/bash -o pipefail -c 'git commit -n -m x'"
blocks "bash -c \"bash -c 'git commit -n -m x'\""
blocks "x=\$(bash -c 'git commit -n -m x')"
blocks "bash -c 'true a' && git commit -n -m x"
# シェルに渡すヒアドキュメント
blocks $'bash <<EOF\ngit commit -n -m x\nEOF'
blocks $'cat <<EOF | bash\ngit commit -n -m x\nEOF'
blocks $'cat <<\'EOF\' | sudo sh -s\ngit commit -n -m x\nEOF'

# --- 通す ---
passes 'ls -n'
passes 'git log -n 5'
passes 'git commit -m "fix -n --no-verify"'
passes "git commit -m 'bash -c \"git commit -n\"'"
passes 'git commit -mn'
passes 'git commit -m x -- -n'
passes $'git commit -m "$(cat <<\'EOF\'\nit\'s --no-verify\nEOF\n)"'
passes $'git commit -F - <<EOF\ngit commit -n | bash\nEOF'
passes $'cat <<EOF | tee x.sh\ngit commit -n -m x\nEOF'
passes "bash -c 'git commit -m \"about -n\"'"
passes "bash -c 'git log -n 5'"
passes 'git config core.hooksPath'
passes 'git config --get core.hooksPath'
passes 'git config core.hooksPath githooks'
passes 'grep -r GIT_CONFIG_KEY_0=core.hooksPath .'
passes 'echo git commit -n'
passes 'rg -n git commit -n README.md'

echo "guard-git-hooks: $total 件中 $failed 件失敗"
[ "$failed" -eq 0 ]
