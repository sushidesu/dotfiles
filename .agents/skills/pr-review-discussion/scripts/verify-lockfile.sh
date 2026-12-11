#!/usr/bin/env bash
# 生成物原則「再生成で検証する」の lockfile 版。
# head SHA を一時 worktree に checkout し、.node-version の Node で
# `npm install --package-lock-only` を実行して lockfile が安定か確かめる。
# 使い方: verify-lockfile.sh <SHA> <dir>   dir は package-lock.json のあるディレクトリ
set -euo pipefail

sha=${1:?usage: verify-lockfile.sh <SHA> <dir>}
dir=${2:?usage: verify-lockfile.sh <SHA> <dir>}

wt=$(mktemp -d "${TMPDIR:-/tmp}/verify-lockfile.XXXXXX")
cleanup() { git worktree remove --force "$wt" >/dev/null 2>&1 || true; rm -rf "$wt"; }
trap cleanup EXIT

git worktree add "$wt" "$sha" >/dev/null 2>&1

node_version_file="$wt/$dir/.node-version"
[ -f "$node_version_file" ] || node_version_file="$wt/.node-version"
[ -f "$node_version_file" ] || { echo "error: .node-version not found" >&2; exit 1; }
node_version=$(cat "$node_version_file")

echo "regenerating with node $node_version in $dir/ ..."
(cd "$wt/$dir" && fnm exec --using "$node_version" npm install --package-lock-only --ignore-scripts >/dev/null 2>&1)

if git -C "$wt" diff --quiet -- "$dir/package-lock.json"; then
  echo "STABLE: 再生成で差分ゼロ"
else
  echo "CHANGED: 再生成で差分あり"
  git -C "$wt" diff --stat -- "$dir/package-lock.json"
  git -C "$wt" diff -- "$dir/package-lock.json" | head -60
fi
