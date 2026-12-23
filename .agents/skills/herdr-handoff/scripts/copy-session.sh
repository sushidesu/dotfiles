#!/bin/bash
# 同じパスを使う Mac 間で、指定した Pi セッションとその子履歴だけをコピーする
set -euo pipefail

fail() { echo "$*" >&2; exit 1; }
[[ $# == 2 ]] || fail '使い方: copy-session.sh <SSH接続先> <Piセッションの絶対パス>'
target=$1
session=$2
dir=${session%/*}
file=${session##*/}

# SSH のリモートシェルと rsync の両方でそのまま扱えるパスに限定する
[[ $target =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.@-]*$ ]] || fail 'SSH のホスト名または別名を指定してください'
project=${dir##*/}
[[ $HOME =~ ^/[a-zA-Z0-9_./-]+$ && $project =~ ^--[a-zA-Z0-9._-]+$ && $dir == "$HOME/.pi/agent/sessions/$project" ]] || fail 'Pi の標準保存先ではありません'
[[ -f $session && ! -L $session && $file =~ ^[a-zA-Z0-9._-]+\.jsonl$ ]] || fail '対象の JSONL を確認してください'
id=$(head -n 1 "$session" | jq -er 'select(.type == "session") | .id')
[[ $id =~ ^[a-fA-F0-9][a-fA-F0-9-]*$ && $file == *"_$id.jsonl" ]] || fail 'ファイル名とセッション ID が一致しません'

cd "$dir"
paths=("./$file")
if [[ -e $id || -L $id ]]; then
  [[ -d $id && -z $(find "./$id" ! -type d ! -type f -print -quit) ]] || fail '子履歴に通常のファイル・ディレクトリ以外が含まれます'
  paths+=("./$id")
fi

manifest() {
  find "$@" -type f -exec shasum -a 256 {} + | LC_ALL=C sort
}
remote() { ssh -o BatchMode=yes "$target" bash -s -- "$@"; }

before=$(manifest "${paths[@]}")
# 同じ ID の並行転送を防ぎ、照合前の履歴を Pi に公開しない
stage=$dir/.handoff-$id
remote "$HOME" "$dir" "$id" "$stage" <<'REMOTE'
set -euo pipefail
[[ $HOME == "$1" ]] || { echo '移管先の HOME が異なります' >&2; exit 1; }
umask 077
mkdir -p "$2"
cd "$2"
mkdir "$4"
for path in "$3" *_"$3".jsonl; do
  if [[ -e $path || -L $path ]]; then
    rmdir "$4"
    echo "移管先に同じ ID のデータがあります: $path" >&2
    exit 1
  fi
done
REMOTE

rsync -rt -e 'ssh -o BatchMode=yes' "${paths[@]}" "$target:$stage/"
after=$(remote "$stage" "${paths[@]}" <<REMOTE
set -euo pipefail
$(declare -f manifest)
cd "\$1"
shift
manifest "\$@"
REMOTE
)
[[ $after == "$before" ]] || fail '移管先のファイル一覧または SHA-256 が一致しません'
current=$(manifest "${paths[@]}")
[[ $current == "$before" && ( ${#paths[@]} == 2 || ! -e $id ) ]] || fail '転送中に移管元の履歴が変わりました'

# 親 JSONL が開ける時点で子履歴もそろっているようにする
remote "$stage" "$id" "$file" <<'REMOTE'
set -euo pipefail
cd "$1"
for path in "$2" "$3"; do
  [[ -e $path ]] || continue
  [[ ! -e ../$path && ! -L ../$path ]] || exit 1
  mv -n "./$path" ../
  [[ ! -e $path ]] || exit 1
done
cd ..
rmdir "$1"
REMOTE
printf '照合済み: %s (%s ファイル)\n' "$id" "$(grep -c '^' <<< "$before")"
