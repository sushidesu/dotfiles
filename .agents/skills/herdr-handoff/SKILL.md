---
name: herdr-handoff
description: Herdr のローカルタブで進めている Pi の作業を、会話・サブエージェントの履歴ごと別の PC の Herdr に移して再開するときに使う。「このタブの作業を mini に移管」「リモート PC でセッションの続きをしたい」など。単にリモートに接続するだけなら使わない。
---

# Herdr の作業を別の PC に移す

Pi のセッションをコピーし、移管先で同じ ID を開く。プロセスやターミナルのスクロール履歴を移すわけではない。移管元のタブと履歴は残し、再開後は両方で同じセッションを進めない。

## 1. 対象を確定する

`test "${HERDR_ENV:-}" = 1` が失敗したら操作せず、移管元のタブから依頼してもらう。`herdr --help` と `herdr --skill` でインストール済みの操作方法を確認する。

```bash
herdr pane layout --pane "$HERDR_PANE_ID"
herdr pane list --workspace "$HERDR_WORKSPACE_ID" |
  jq --arg tab "$HERDR_TAB_ID" --arg me "$HERDR_PANE_ID" '
    .result.panes[] | select(.tab_id == $tab and .pane_id != $me) |
    {pane_id, agent, agent_status, cwd, foreground_cwd, agent_session}'
herdr machine list --json
```

- フォーカス中のタブではなく呼び出し元を基準にする。移管作業用の自分のペインは除く。件数や対象が曖昧なら、ペインと作業名を示して確認する。
- レイアウトの座標順に、ペイン、作業名、cwd、`agent_session.value` の絶対パス、JSONL 先頭の `id` と `cwd` を対応付ける。`agent=pi`、`kind=path` を確認する。更新時刻や `pi -c` から推測しない。Pi 以外の作業は分けて扱う。
- `machine` は保存済みプロファイルの ID またはラベル、`target` は同じプロファイルの SSH 接続先。例では両方 `mini` でも別の値として扱う。SSH の接続先がユーザーの指定した PC であることを確認する。

```bash
herdr --machine "$machine" workspace list
herdr --machine "$machine" tab list --workspace "$workspace"
herdr --machine "$machine" pane list --workspace "$workspace"
ssh -o BatchMode=yes "$target" 'hostname; echo "$HOME"; pi --version; command -v rsync shasum'
```

移管先の ID は必ず移管先で取得する。以降、移管先の Herdr 操作には毎回 `--machine "$machine"` を付ける。仮タブは `pane process-info --pane ID` と `pane read ID` で空のシェルと確認できた場合だけ使う。既に同じセッションが開かれていたら上書きも再起動もしない。

## 2. コードと定期実行を確認する

- cwd ごとに両 PC の `git remote get-url origin`、`git status -sb`、`git rev-parse HEAD`、`git worktree list` を照合する。移管先の別作業が使っていないことも確認する。移管先がクリーンで同じコミットを持つ場合だけ対象ブランチに切り替え、HEAD を再確認する。未コミット差分、未転送コミット、パスの違いがあれば、どう移すか先に相談する。勝手に reset、stash、push しない。
- `herdr agent read ID --lines 20` で入力途中・承認待ち・実行中の子タスクがないか確認する。`idle` だけで判断しない。転送開始から再開確認まで、移管元の対象セッションには入力しないよう伝える。
- 両 PC で `<cwd>/.pi/subagent-schedules/<id>.json` を確認する。移管元にジョブがなくても、移管先に同じ ID の定義が残っていれば起動せずに確認する。移管元に有効なジョブがあれば、移管先でも続けるか確認する。Pi は再開時にジョブを復元するため、両 PC で同時に有効にしない。
  1. 実行中の回が完了したら、ジョブ定義と参照する既読ファイルなどを保全する。移管先の必要な CLI・アクセス権を確認する。認証情報はコピーしない。
  2. 許可を得て移管元の `/agents` → `Scheduled jobs` で対象だけを停止し、停止を確認する。ファイル移動だけでは実行中のタイマーは止まらない。
  3. 継続する場合だけ、退避した定義と必要な状態を移管先の同じパスへ、既存ファイルを上書きせずに転送・照合する。`/tmp` 配下は専用ディレクトリを安全に新規作成できる場合だけ使う。停止後に移管が中断したら、停止中であることを伝える。

## 3. 履歴をコピーする

同じ HOME・cwd、標準の Pi 保存先を使う Mac 間が対象。`skill_dir` はこの `SKILL.md` のあるディレクトリ。対象ごとに、手順1で特定したパスをそのまま渡す。

```bash
"$skill_dir/scripts/copy-session.sh" "$target" "$session_file"
```

スクリプトは親 JSONL と隣の `<id>/` 以下だけを転送し、両端のファイル一覧と SHA-256 を照合する。同じ ID の履歴や転送用ディレクトリ `.handoff-<id>/` が移管先にあれば停止する。エラー時は両端の状態と並行転送の有無を調べる。途中のデータを開いたり、削除して再試行したりしない。`~/.pi` 全体、ほかの会話、認証・信頼設定は移さない。定期実行のファイルは別扱い。

## 4. 配置して再開する

指定されたタブで、作業順と cwd を保ってペインを作る。横3列なら最初のシェルを `--direction right --ratio 0.333333` で分割し、返された右ペインを `--ratio 0.5` で分割する。新しい ID は `.result.pane.pane_id` から読む。既存のペインは閉じない。

```bash
herdr --machine "$machine" pane split "$pane" --direction right --ratio "$ratio" --cwd "$cwd" --no-focus
herdr --machine "$machine" agent start "$name" --kind pi --pane "$dest_pane" -- --session "$id"
herdr --machine "$machine" pane list --workspace "$workspace"
herdr --machine "$machine" pane read "$dest_pane" --lines 25
```

- 起動前にシェルの cwd と、定期実行の定義が意図どおりかを確認する。`name` は移管先で一意にする。コマンドがタイムアウトしたら、再試行前に実際のペインを確認する。
- `agent start` の成功や `idle` だけでは再開済みとしない。各ペインで `agent_session.value` と最後の会話が一致し、入力できることを確認する。`Trust project folder?` などの承認はユーザーに任せる。確認のための新しいメッセージは送らない。
- 移管先のマシン・ワークスペース・タブ、各作業の再開状況、定期実行の停止・再開状況、残った操作を伝える。「コピー済み」「承認待ち」「再開確認済み」を区別する。ユーザーが操作を引き取ったら、それ以上触らない。
