#!/usr/bin/env bash
# フェーズ0(把握)のダイジェストを1コマンドで出す。
# 使い方: pr-overview.sh <PR>
# 出力: メタデータ / 変更ファイル / body 冒頭 / review 一覧 / 既存コメント(先頭200字) / diff --stat
set -euo pipefail

pr=${1:?usage: pr-overview.sh <PR>}

meta=$(gh pr view "$pr" --json title,author,state,headRefOid,headRefName,baseRefName,body,files)

echo "=== meta"
echo "$meta" | jq -r '"\(.title)\nauthor: \(.author.login)  state: \(.state)\nhead: \(.headRefOid)  (\(.headRefName))\nbase: \(.baseRefName)\nfiles: \(.files | length)"'

echo "=== files"
echo "$meta" | jq -r '.files[].path'

echo "=== body (first 2500 chars)"
echo "$meta" | jq -r '.body[0:2500]'

echo "=== reviews"
gh api "repos/{owner}/{repo}/pulls/$pr/reviews" --jq '.[] | "\(.user.login) \(.state)"' | sort | uniq -c | sort -rn

echo "=== comments"
gh api "repos/{owner}/{repo}/pulls/$pr/comments" --paginate \
  --jq '.[] | "--- id:\(.id) reply_to:\(.in_reply_to_id) \(.user.login) \(.path):\(.line)\n\(.body | .[0:200])"'

head_sha=$(echo "$meta" | jq -r .headRefOid)
head_ref=$(echo "$meta" | jq -r .headRefName)
base_ref=$(echo "$meta" | jq -r .baseRefName)

echo "=== diff --stat (origin/$base_ref...$head_sha)"
if git fetch origin "$head_ref" "$base_ref" >/dev/null 2>&1; then
  git diff --stat "origin/$base_ref...$head_sha" | tail -30
else
  echo "(fetch failed — マージ済み等でブランチが無い場合: git fetch origin refs/pull/$pr/head して git show <SHA>:<path> で参照)"
fi
