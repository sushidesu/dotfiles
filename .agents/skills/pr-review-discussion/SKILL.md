---
name: pr-review-discussion
description: ユーザーと議論しながら進める対話型の PR レビュー。「PR について議論したい」「一緒にレビューしたい」「この PR の〜が気になるので話したい」「レビューコメントを書きたい」のように、議論・コメント作成の意図があるときに使う。論点出し → 1論点ずつの事実検証と議論 → コメント草案の事前レビュー → pending review への積み上げ、までを扱う(公開の submit はユーザーが GitHub 上で行う)。単に「PR をレビューして」と一括レビューを求められた場合は組み込みの review スキルを使い、手元の working diff は code-review を使う(このスキルの対象外)。
---

# 対話型 PR レビューのフロー

最初に同ディレクトリの [PRINCIPLES.md](PRINCIPLES.md) を読む。論点出し・議論・コメント文面はこの原則に照らして行う。

定型操作は `scripts/` のスクリプトを使う(生の gh / GraphQL を書き直さない):

- `scripts/pr-overview.sh <N>` — フェーズ0の把握一式(メタデータ / files / body / reviews / 既存コメント / diff --stat)
- `scripts/pr-pending.sh` — pending review の操作。`list <N>` / `add <N> <path> <line> [-s startLine] [--left] -f <bodyfile>`(pending が無ければ作成して積む)/ `edit <commentId> -f <bodyfile>` / `delete <commentId>` / `submit <N> -m <summary>`
- `scripts/verify-lockfile.sh <SHA> <dir>` — lockfile を一時 worktree で再生成し安定か検証(dir は package-lock.json のあるディレクトリ)

レビューの結論を出すのはユーザー。あなたの仕事は事実の検証と、根拠を伴う判断の提示。
選択肢を並べて委ねるのは真のトレードオフがあるときだけ。
「壊れない」と「そうすべき」は別で、「問題ない」と勝手に断定しない。
検証済みの事実と未検証の推測は、全フェーズを通じて区別して示す。
**1メッセージ1論点** — 議論・監査・既存コメントの処理を含む全フェーズで、複数項目を一括で諮らない。

## フェーズ0: 把握

- `gh pr view <N> --json title,author,state,headRefOid,headRefName,files` と `gh pr diff <N>` で全体把握。
  **author を必ず確認する** — 自分の PR か他人のかで、文面の前提と過去の約束の主語の解釈が変わる
- **既存のレビューコメントを読む**: `gh api repos/<owner>/<repo>/pulls/<N>/comments --paginate`
  (議論済み・対応済みの論点を重複して出さないため。review 本体は `/pulls/<N>/reviews`)
- `git fetch origin <headRefName>` したうえで、以降の検証は headRefOid の SHA に対して行う。
  ブランチが削除済み(マージ後など)で fetch が失敗したら `git fetch origin refs/pull/<N>/head`:
  `git show <SHA>:<path>` / `git grep <pattern> <SHA> -- <path>`
  (ローカル checkout は別ブランチで古い。FETCH_HEAD は次の fetch で上書きされるため SHA を使う)
- 変更の系譜が論点になりそうなら `git log origin/<base>..<SHA>` とコミット単位の diff
- CI の pass/fail の追跡はレビュアーの責務ではない。論点にも挙げない

## フェーズ1: 論点出し

論点候補を番号付きの一覧で出す。ユーザーが選んだ論点だけを 1 つずつ深め、先回りして複数論点を展開しない。

## フェーズ2: 論点ごとの議論ループ

0. **ゼロからの説明**: 論点に入るときは必ず最初に、対象コードの提示(どのファイルの・どのコードか、
   実物の引用つき)と「この論点が問うこと」をゼロから説明し、合意を得てから検証に進む。
   機械的検証だけで消える見込みの論点は、ユーザーの了解を取ればまとめて実行してよい
1. **事実検証**: 機械的に検証できる主張は必ず実行して確かめる(利用箇所の grep、実装との突き合わせ等)
2. **steelman**: 反対側の最良の主張を立て、事実で潰すか生かすかを示す
3. **説明**: 結論・提案・選択肢・草案のどれであれ、出す前にまず「どのコードに・どんな懸念があり・
   どうあるべきか」を、対象コードを引用しながら平易な文章で提示して合意を得る。分量・粒度・文体は
   [DIALOGUE.md](DIALOGUE.md) の模範に合わせる。あるべき姿を先に固め、そこから何をコメントするか・
   どの順番で伝えるかを導く。符丁・造語の禁止は議論の出力にも適用する
4. 議論から一般原則が出たら明文化し、PRINCIPLES.md の既存原則と照合する。新規ならフェーズ4の追記案に持ち越す
5. 論点の結論を提示する前に、自問チェック「対象の評価を始める前に」を全項目通す

## フェーズ3: コメント作成と投稿

**論点ごとに草案を確定させる。草案は必ず事前レビューに出し、ユーザーの明示的な OK が出るまで投稿しない。**
草案は、合意済みの説明を [EXAMPLES.md](EXAMPLES.md) の模範例の文体・構成に変換したもの。
提示前に自問チェック「文面を出す前に」を全項目通し、タグと anchor の案も文面と一緒に確認する。

形態の選び方:

- デフォルトは **pending review に積む**: 確定した草案から順に積み、全論点が終わったらユーザーが
  GitHub 上で submit する(submit 前に全体を見直せる)
- 同じコード箇所・同じ処理の流れに触れる未議論の論点が残っているうちは積まない
  (後から統合すると、積んだものの削除・書き直しになる)
- **個別の指摘はインラインコメント**として指摘対象のコードに anchor する。定義側か利用側かで迷ったら、
  読み手に文脈が伝わる方(例: 複製パターンの指摘なら、今回複製が増えた場所)
- **原則や総評は review の summary body**。原則が特定のコードに紐づくなら、そこへのインライン主コメントでもよい
- 同一 review 内の相互参照は URL を使わず「summary の原則Nと同様に」と書く
  (submit まで確定 URL が無い。同じ review として一緒に表示されるので文脈は通じる)
- **即時投稿(REST)を使うのは pending に積まない場合だけ**: 既存スレッドへの返信、submit 後の追加単発、
  review をまたいで URL 参照が要る構成。URL 参照構成では主コメントを先に投稿して html_url を得てから残りを投稿する

手順:

1. 投稿直前に headRefOid を再確認する。author が push していたら行番号を確定し直す
2. anchor 行番号を head の実ファイルで確定する: `git show <SHA>:<path> | grep -n <目印>`。
   その行が diff hunk 内にあることを確認する — hunk 外の行への inline は失敗する。
   hunk 外にしか置けない指摘は summary か file-level コメント(`subject_type: "file"`)に回す
3. pending に積む: まず既存の pending review の有無を確認し、あればそれに積む(1 PR に pending は1つ)。
   初回は GraphQL `addPullRequestReview`(input: pullRequestId と summary の body。event を渡さないと PENDING)、
   以降は `addPullRequestReviewThread`(input: pullRequestReviewId, path, line, body。複数行は startLine、
   line は head 実ファイルの行番号、削除行は side: LEFT を明示)。
   pending の summary body は後から編集できないため、作成時に入れるか、submit 時にユーザーが書く
4. 即時投稿(REST)の場合は JSON を scratchpad に書いて投稿する:
   - 個別: `gh api repos/<owner>/<repo>/pulls/<N>/comments --method POST --input <file>`。
     フィールドは `commit_id`(head SHA), `path`, `line`, `side`(通常 `"RIGHT"`、削除行は `"LEFT"`)。
     複数行 anchor は `start_line` + `start_side`、既存スレッドへの返信は `in_reply_to`
   - 一括 review(即時公開の一式を summary 付きで出す場合): `POST /repos/<owner>/<repo>/pulls/<N>/reviews` に
     `body` + `comments[]` + `event: "COMMENT"`

## フェーズ4: 蓄積と締め

- **submit 前監査**: 全論点の終了後、積んだ全コメントの全文を PRINCIPLES.md と自問チェックに照らして
  点検し、発見は1件ずつ諮る
- 確立した原則は PRINCIPLES.md への**追記案を提示し、OK 後に**同ファイル冒頭の規約に従って追記する。メモリには保存しない
- 積んだ/投稿したコメントの一覧表(論点 / アンカー / リンクは確定分のみ)を提示して締める。
  pending の場合、submit が GitHub 上でのユーザー操作として残っていることを明示する
