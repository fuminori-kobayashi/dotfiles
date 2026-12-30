#!/usr/bin/env bash
# Claude Code の PreToolUse フック (.claude/settings.json から、Bash・Monitor・PowerShell のツールで呼ぶ)。
# Claude が git のフック (githooks/ の Betterleaks の検査) を飛ばすコマンドを実行しようとしたら止める。
#   - git の --no-verify (git commit、git push など)、git commit の -n (-an のようにまとめたものも)
#   - core.hooksPath を githooks 以外にする・外す (git config、git -c、git --config-env、
#     環境変数 GIT_CONFIG_KEY_<n>・GIT_CONFIG_PARAMETERS。大文字小文字は問わない)
# コマンドを簡単に字句解析してから調べる:
#   - ; && || | & 改行、( )、$( )、` ` で区切った、1 つずつのコマンドを調べる
#   - 引用符で囲んだ、空白を含む文字列 (コミットメッセージなど) の中身は見ない。中の $( ) と ` ` は調べる。
#     bash -c、sh -c などに渡す文字列は、コマンドとして調べる
#   - ヒアドキュメントの中身は見ない。ただし bash、sh、ssh などに渡すもの (| bash も) は、コマンドとして調べる。
#     終わりの行が見つからないとき (<< を誤って見つけたときなど) も、中身を調べる
#   - core.hooksPath の値を読むだけのコマンド (git config --get、grep など) は止めない。
#     echo、printf、grep、rg の引数に書いただけのものも止めない
# 文字列での判定なので、わざと書き方を変えた回避 (eval、変数に入れたコマンド、.git/config の直接の書き換えなど) までは防げない。
# ユーザーが端末で打つコマンドには関係しない。
# 終了コード 2 で止めると、標準エラーの内容が Claude に伝わる。
# macOS の bash 3.2 でも動くように書く (${x,,}、連想配列、mapfile を使わない)。

# 1 バイトずつ扱う (日本語などは、区切りの記号とまちがえないので、バイトのままでよい)
export LC_ALL=C

block() {
  echo "このリポジトリでは、git のフック (Betterleaks の検査) を飛ばせません: $1" >&2
  echo "フックで止まったときは、原因を直すか、ユーザーに伝えて判断を仰いでください (AGENTS.md)。" >&2
  exit 2
}

input=$(cat)

# 入力の JSON から、実行しようとしているコマンドを取り出す (jq か python3)
cmd="" extracted=0
if command -v jq >/dev/null 2>&1 &&
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null); then
  extracted=1
elif command -v python3 >/dev/null 2>&1 &&
  cmd=$(printf '%s' "$input" | python3 -I -c 'import json,sys
c = json.load(sys.stdin).get("tool_input", {}).get("command", "")
sys.stdout.buffer.write(str(c).encode("utf-8"))' 2>/dev/null); then
  extracted=1
fi
if (( ! extracted )); then
  # 取り出せないときは、git を含むコマンドを止める (JSON のままでは正しく調べられないため)
  case $input in
    *[Gg][Ii][Tt]*) block "jq も python3 も使えないので、コマンドを調べられません (どちらかを入れてください)" ;;
  esac
  exit 0
fi
case $cmd in
  *[Gg][Ii][Tt]*) ;;
  *) exit 0 ;;
esac

# --- 1. ヒアドキュメントの中身を除く -------------------------------------------

# <<EOF、<<-EOF、<<'EOF'、<<"EOF"、<<\EOF。<<< は文字列なので除く
# 4: '' で囲んだ区切り、5: "" で囲んだ区切り、6: 囲まない区切り
IFS= read -r re_heredoc <<'RE'
(^|[^<])<<(-?)[[:space:]]*('([^']*)'|"([^"]*)"|\\?([^][:space:]<>;&|()'"]+))
RE
# 中身をコマンドとして実行するもの (bash <<EOF など)
re_shell='(^|[[:space:]/])(bash|sh|zsh|dash|ksh|ssh)([[:space:];&|)]|$)'

text=${cmd//$'\r'/}
stripped="" body="" delim="" strip_tabs=0
while IFS= read -r l || [[ -n $l ]]; do
  if [[ -n $delim ]]; then
    t=$l
    (( strip_tabs )) && t=${t#"${t%%[!$'\t']*}"}
    # 終わりの行。$( ) の中では EOF) のように続けて書いても終わるので、後ろに続くものは残して調べる
    if [[ $t == "$delim" || $t == "$delim"[\)\;\&\|[:space:]]* ]]; then
      stripped+=${t#"$delim"}$'\n'
      delim="" body=""
    else
      body+=$l$'\n'
    fi
    continue
  fi
  stripped+=$l$'\n'
  if [[ $l =~ $re_heredoc ]]; then
    d=${BASH_REMATCH[4]}${BASH_REMATCH[5]}${BASH_REMATCH[6]}
    st=${BASH_REMATCH[2]}
    pre=${l%%<<*}
    pre=${pre##*[;\&\|\(]}
    # cat <<EOF | bash のように、後ろのパイプで渡すもの
    post=${l#*<<}
    case $post in
      *'|'*) post=${post#*|} ;;
      *) post="" ;;
    esac
    if [[ -n $d && ! $pre =~ $re_shell && ! $post =~ $re_shell ]]; then
      delim=$d
      if [[ -n $st ]]; then strip_tabs=1; else strip_tabs=0; fi
    fi
  fi
done <<<"$text"
# 終わりの行がなかったときは、中身もコマンドとして調べる
[[ -n $delim ]] && stripped+=$body

# --- 2. 字句解析: 1 行に 1 つのコマンドにする ----------------------------------
# 空白を含む引用符の文字列や、$( ) などの置き換えは _Q_ という 1 語にする。
# $( )、( )、` ` の中のコマンドは、NESTED に別の行として足す。

T=$stripped
I=0
N=${#T}
# T の $1 バイト目を C に入れる。T から直接 1 文字ずつ取ると、そのたびに bash が T 全体の長さを数え、
# 長いコマンドでとても遅くなるので、2KB ずつの窓 W から取る
WS=2048
WB=0
W=${T:0:WS}
at() {
  if (( $1 < WB || $1 >= WB + WS )); then
    WB=$1
    W=${T:WB:WS}
  fi
  C=${W:$1-WB:1}
}
NESTED=""
L_OUT=""
R=""

norm() {
  case $1 in
    '' | *[[:space:]]*) R=_Q_ ;;
    *) R=$1 ;;
  esac
}

# $1 を別のコマンドとして字句解析し、NESTED に足す
lex_sub() {
  local sT=$T sI=$I sN=$N sW=$W sWB=$WB
  T=$1 I=0 N=${#1} WB=0 W=${1:0:WS}
  lex_u 0
  NESTED+=$'\n'$L_OUT
  T=$sT I=$sI N=$sN W=$sW WB=$sWB
}

# bash -c '...' のように、引用符の文字列 $2 をコマンドとして実行するものなら、中身も調べる。
# $1 は、文字列の前までの字句解析の結果
re_shell_c='(^|[[:space:]/])(bash|sh|zsh|dash|ksh)[[:space:]]+([^[:space:]]+[[:space:]]+)*-[A-Za-z]*c[[:space:]]+[$]?$'
check_shell_c() {
  [[ $2 == *[[:space:]]* && ${1##*$'\n'} =~ $re_shell_c ]] && lex_sub "$2"
  return 0
}

# 引用符の外。$1 が 1 なら、対応する ) で終わる。結果は L_OUT
lex_u() {
  local close=$1 o="" c q
  while (( I < N )); do
    at $I
    c=$C
    case $c in
      '\')
        # \ 改行は行をつなぐ。ほかは、次の 1 文字をそのまま (\-\-no-verify なども見つける)
        at $((I + 1))
        [[ $C == $'\n' ]] || o+=$C
        I=$((I + 2))
        ;;
      "'")
        q=""
        I=$((I + 1))
        while (( I < N )); do
          at $I
          I=$((I + 1))
          [[ $C == "'" ]] && break
          q+=$C
        done
        check_shell_c "$o" "$q"
        norm "$q"
        o+=$R
        ;;
      '"')
        I=$((I + 1))
        lex_dq
        q=$R
        check_shell_c "$o" "$RAW"
        o+=$q
        ;;
      '`')
        I=$((I + 1))
        lex_bt
        o+=_Q_
        ;;
      '(')
        I=$((I + 1))
        lex_u 1
        NESTED+=$'\n'$L_OUT
        o+=_Q_
        ;;
      ')')
        I=$((I + 1))
        if (( close )); then
          L_OUT=$o
          return
        fi
        o+=$'\n'
        ;;
      '&')
        # 2>&1、&> はリダイレクトなので区切らない
        at $((I + 1))
        if [[ ${o: -1} == [\<\>] || $C == '>' ]]; then o+=$c; else o+=$'\n'; fi
        I=$((I + 1))
        ;;
      ';' | '|' | $'\n')
        o+=$'\n'
        I=$((I + 1))
        ;;
      '#')
        # 語の始めの # から行末までは、コメント
        if [[ -z $o || ${o: -1} == [[:space:]] ]]; then
          while (( I < N )); do
            at $I
            [[ $C == $'\n' ]] && break
            I=$((I + 1))
          done
        else
          o+=$c
          I=$((I + 1))
        fi
        ;;
      *)
        o+=$c
        I=$((I + 1))
        ;;
    esac
  done
  L_OUT=$o
}

# "" の中。結果 (1 語) は R、\ を外した中身は RAW
RAW=""
lex_dq() {
  local s="" c nested=0
  while (( I < N )); do
    at $I
    c=$C
    case $c in
      '\')
        at $((I + 1))
        s+=$C
        I=$((I + 2))
        ;;
      '"')
        I=$((I + 1))
        break
        ;;
      '`')
        I=$((I + 1))
        lex_bt
        nested=1
        ;;
      '$')
        at $((I + 1))
        if [[ $C == '(' ]]; then
          I=$((I + 2))
          lex_u 1
          NESTED+=$'\n'$L_OUT
          nested=1
        else
          s+=$c
          I=$((I + 1))
        fi
        ;;
      *)
        s+=$c
        I=$((I + 1))
        ;;
    esac
  done
  if (( nested )); then R=_Q_; else norm "$s"; fi
  RAW=$s
}

# `` の中。中身を別のコマンドとして字句解析し、NESTED に足す
lex_bt() {
  local s="" c
  while (( I < N )); do
    at $I
    c=$C
    case $c in
      '\')
        at $((I + 1))
        s+=$C
        I=$((I + 2))
        ;;
      '`')
        I=$((I + 1))
        break
        ;;
      *)
        s+=$c
        I=$((I + 1))
        ;;
    esac
  done
  lex_sub "$s"
}

lex_u 0
all=$L_OUT$'\n'$NESTED

# --- 3. 1 つずつのコマンドを調べる ---------------------------------------------

is_hookspath() {
  local r=1
  shopt -s nocasematch
  [[ $1 == core.hookspath ]] && r=0
  shopt -u nocasematch
  return $r
}

is_core() {
  local r=1
  shopt -s nocasematch
  [[ $1 == core ]] && r=0
  shopt -u nocasematch
  return $r
}

# git -c name=value、git --config-env name=envvar
check_override() {
  is_hookspath "${1%%=*}" && block "core.hooksPath の変更 (git -c / --config-env)"
  return 0
}

# git commit の -n (--no-verify の短い形)。値をとるオプションの値は見ない
check_commit() {
  local skip=0 x b ch j
  for x in "$@"; do
    if (( skip )); then
      skip=0
      continue
    fi
    case $x in
      --) break ;;
      --message | --file | --author | --date | --reuse-message | --reedit-message | --fixup | --squash | \
        --template | --cleanup | --trailer | --pathspec-from-file) skip=1 ;;
      --*) ;;
      -?*)
        b=${x#-}
        j=0
        while (( j < ${#b} )); do
          ch=${b:j:1}
          case $ch in
            n) block "git commit -n" ;;
            # 値をとるもの。後ろに続く文字は値 (-mfix)、なければ次の語が値
            m | F | C | c | t)
              (( j == ${#b} - 1 )) && skip=1
              break
              ;;
            # 値を続けて書けるもの (-S<keyid>、-u<mode>)
            S | u) break ;;
          esac
          j=$((j + 1))
        done
        ;;
    esac
  done
  return 0
}

# git config で core.hooksPath を githooks 以外にする・外す
check_config() {
  local n=$# x i key=-1 write=0 read=0 scope=0 section=0 value=""
  local -a a
  a=("$@")
  case ${a[0]} in
    get | list) return 0 ;;
    unset) write=1 ;;
    remove-section | rename-section) section=1 ;;
  esac
  for (( i = 0; i < n; i++ )); do
    x=${a[i]}
    if is_hookspath "$x"; then
      key=$i
      continue
    fi
    case $x in
      --unset | --unset-all | --replace-all | --add) write=1 ;;
      --remove-section | --rename-section) section=1 ;;
      --get | --get-all | --get-regexp | --get-urlmatch | -l | --list) read=1 ;;
      --global | --system | --worktree | -f | --file | --file=* | --blob | --blob=*) scope=1 ;;
    esac
  done
  if (( section )); then
    for x in "${a[@]}"; do
      is_core "$x" && block "core.hooksPath の変更 (core セクションの削除・名前の変更)"
    done
  fi
  (( key < 0 )) && return 0
  (( write )) && block "core.hooksPath の変更 (git config)"
  (( read )) && return 0
  # キーの後ろの値。なければ読むだけ
  for (( i = key + 1; i < n; i++ )); do
    case ${a[i]} in
      -*) ;;
      *)
        value=${a[i]}
        break
        ;;
    esac
  done
  [[ -z $value ]] && return 0
  [[ $value == githooks ]] && (( ! scope )) && return 0
  block "core.hooksPath の変更 (git config)"
}

# git の呼び出し (/usr/bin/git なども)。大文字小文字は問わない (Windows、macOS では Git でも動くため)
re_git='(^|[[:space:]/])[Gg][Ii][Tt]([[:space:]]+(.*))?$'

# 環境変数での core.hooksPath の指定 (コマンドの前、env、export)
re_env='^[[:space:]]*((env|export|sudo)[[:space:]]+)*([A-Za-z_][A-Za-z_0-9]*=[^[:space:]]*[[:space:]]+)*GIT_CONFIG_(KEY_[0-9]+=core[.]hookspath|PARAMETERS=[^[:space:]]*core[.]hookspath)'
check_env() {
  local r=1
  shopt -s nocasematch
  [[ $1 =~ $re_env ]] && r=0
  shopt -u nocasematch
  (( r )) || block "core.hooksPath の変更 (環境変数 GIT_CONFIG_*)"
}

check_seg() {
  local seg=$1 rest x k sub
  local -a w
  check_env "$seg"
  # 引数を表示・検索するだけで、実行しないコマンド
  read -r x rest <<<"$seg"
  case $x in
    echo | printf | grep | rg) return 0 ;;
  esac
  [[ $seg =~ $re_git ]] || return 0
  rest=${BASH_REMATCH[3]}
  read -r -a w <<<"$rest"

  for x in "${w[@]}"; do
    case $x in
      --no-veri*) block "--no-verify" ;;
    esac
  done

  # git のオプション (サブコマンドの前)
  k=0
  while (( k < ${#w[@]} )); do
    x=${w[k]}
    case $x in
      -c | --config-env)
        check_override "${w[k + 1]}"
        k=$((k + 2))
        ;;
      --config-env=*)
        check_override "${x#*=}"
        k=$((k + 1))
        ;;
      -C | --git-dir | --work-tree | --namespace | --super-prefix | --list-cmds) k=$((k + 2)) ;;
      -*) k=$((k + 1)) ;;
      *) break ;;
    esac
  done
  sub=${w[k]}
  case $sub in
    commit) check_commit "${w[@]:k+1}" ;;
    config) check_config "${w[@]:k+1}" ;;
  esac
  return 0
}

while IFS= read -r seg; do
  check_seg "$seg"
done <<<"$all"

exit 0
