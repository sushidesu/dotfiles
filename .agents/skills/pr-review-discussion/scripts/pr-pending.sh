#!/usr/bin/env bash
# pending review の操作をまとめた gh ラッパー。
# 使い方:
#   pr-pending.sh list <PR>                                  pending review とコメント一覧(id 付き)
#   pr-pending.sh add <PR> <path> <line> [opts] -f <bodyfile> pending にインラインコメントを積む(無ければ作成)
#       opts: -s <startLine>  複数行 anchor の開始行
#             --left          削除行(side: LEFT)に anchor する
#   pr-pending.sh edit <commentId> -f <bodyfile>             pending コメントの本文を差し替える
#   pr-pending.sh delete <commentId>                         pending コメントを削除する
#   pr-pending.sh submit <PR> [-m <summary>]                 COMMENT として submit する
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

repo_owner() { gh repo view --json owner --jq .owner.login; }
repo_name() { gh repo view --json name --jq .name; }

# その PR の自分の pending review id を返す(無ければ空)
pending_review_id() {
  local pr=$1
  gh api graphql \
    -f query='query($owner: String!, $name: String!, $pr: Int!) {
      repository(owner: $owner, name: $name) {
        pullRequest(number: $pr) { reviews(first: 20, states: PENDING) { nodes { id } } }
      }
    }' \
    -f owner="$(repo_owner)" -f name="$(repo_name)" -F pr="$pr" \
    --jq '.data.repository.pullRequest.reviews.nodes[0].id // empty'
}

cmd_list() {
  local pr=$1
  local rid
  rid=$(pending_review_id "$pr")
  if [ -z "$rid" ]; then
    echo "no pending review"
    return
  fi
  echo "pending review: $rid"
  gh api graphql \
    -f query='query($id: ID!) {
      node(id: $id) { ... on PullRequestReview {
        comments(first: 50) { nodes { id path startLine line body } }
      } }
    }' \
    -f id="$rid" \
    --jq '.data.node.comments.nodes[] | "\(.id) \(.path):\(.startLine // "")-\(.line)\n  \(.body | gsub("\n"; " ") | .[0:100])"'
}

cmd_add() {
  local pr=$1; shift
  local path=$1; shift
  local line=$1; shift
  local start="" side="RIGHT" bodyfile=""
  while [ $# -gt 0 ]; do
    case $1 in
      -s) start=$2; shift 2 ;;
      --left) side="LEFT"; shift ;;
      -f) bodyfile=$2; shift 2 ;;
      *) die "unknown option: $1" ;;
    esac
  done
  [ -n "$bodyfile" ] || die "-f <bodyfile> is required"
  [ -f "$bodyfile" ] || die "body file not found: $bodyfile"

  local head
  head=$(gh pr view "$pr" --json headRefOid --jq .headRefOid)
  echo "head: $head"

  local rid
  rid=$(pending_review_id "$pr")
  if [ -z "$rid" ]; then
    local prid
    prid=$(gh pr view "$pr" --json id --jq .id)
    rid=$(gh api graphql \
      -f query='mutation($prId: ID!) { addPullRequestReview(input: { pullRequestId: $prId }) { pullRequestReview { id } } }' \
      -f prId="$prid" --jq '.data.addPullRequestReview.pullRequestReview.id')
    echo "created pending review: $rid"
  fi

  if [ -n "$start" ]; then
    gh api graphql \
      -f query='mutation($rid: ID!, $path: String!, $line: Int!, $start: Int!, $side: DiffSide!, $body: String!) {
        addPullRequestReviewThread(input: { pullRequestReviewId: $rid, path: $path, line: $line, startLine: $start, side: $side, startSide: $side, body: $body }) {
          thread { id startLine line }
        }
      }' \
      -f rid="$rid" -f path="$path" -F line="$line" -F start="$start" -f side="$side" -f body="$(cat "$bodyfile")" \
      --jq '.data.addPullRequestReviewThread.thread'
  else
    gh api graphql \
      -f query='mutation($rid: ID!, $path: String!, $line: Int!, $side: DiffSide!, $body: String!) {
        addPullRequestReviewThread(input: { pullRequestReviewId: $rid, path: $path, line: $line, side: $side, body: $body }) {
          thread { id line }
        }
      }' \
      -f rid="$rid" -f path="$path" -F line="$line" -f side="$side" -f body="$(cat "$bodyfile")" \
      --jq '.data.addPullRequestReviewThread.thread'
  fi
}

cmd_edit() {
  local cid=$1; shift
  local bodyfile=""
  while [ $# -gt 0 ]; do
    case $1 in
      -f) bodyfile=$2; shift 2 ;;
      *) die "unknown option: $1" ;;
    esac
  done
  [ -n "$bodyfile" ] || die "-f <bodyfile> is required"
  [ -f "$bodyfile" ] || die "body file not found: $bodyfile"
  gh api graphql \
    -f query='mutation($id: ID!, $body: String!) {
      updatePullRequestReviewComment(input: { pullRequestReviewCommentId: $id, body: $body }) {
        pullRequestReviewComment { id }
      }
    }' \
    -f id="$cid" -f body="$(cat "$bodyfile")" \
    --jq '.data.updatePullRequestReviewComment.pullRequestReviewComment.id'
}

cmd_delete() {
  local cid=$1
  gh api graphql \
    -f query='mutation($id: ID!) {
      deletePullRequestReviewComment(input: { id: $id }) {
        pullRequestReview { id comments(first: 1) { totalCount } }
      }
    }' \
    -f id="$cid" --jq '.data.deletePullRequestReviewComment.pullRequestReview'
}

cmd_submit() {
  local pr=$1; shift
  local message=""
  while [ $# -gt 0 ]; do
    case $1 in
      -m) message=$2; shift 2 ;;
      *) die "unknown option: $1" ;;
    esac
  done
  local rid
  rid=$(pending_review_id "$pr")
  [ -n "$rid" ] || die "no pending review on PR #$pr"
  gh api graphql \
    -f query='mutation($rid: ID!, $body: String!) {
      submitPullRequestReview(input: { pullRequestReviewId: $rid, event: COMMENT, body: $body }) {
        pullRequestReview { state url }
      }
    }' \
    -f rid="$rid" -f body="$message" \
    --jq '.data.submitPullRequestReview.pullRequestReview'
}

cmd=${1:-}; shift || true
case $cmd in
  list) cmd_list "$@" ;;
  add) cmd_add "$@" ;;
  edit) cmd_edit "$@" ;;
  delete) cmd_delete "$@" ;;
  submit) cmd_submit "$@" ;;
  *) sed -n '2,12p' "$0"; exit 1 ;;
esac
