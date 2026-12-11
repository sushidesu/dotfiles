# 対話の模範

実セッションで訂正を経て承認された、議論(フェーズ2)の説明。どの模範も題材だけを架空のもの(会議室予約アプリ)に置き換えている。模範を足すときも同じように題材を置き換える。説明の分量・コード引用の粒度・文体の基準はこれらに合わせる。番号付き見出しの重い定型フォーマットではなく、平文+具体コードで書く。コメントの方針・構成を提示する場面も同じ平文で書き、番号+太字ラベルの型に落とさない。

**模範1: コードの見せ方** — 「どのコードか、が断片的でわからない」への修正後、承認された説明。関係する関数を省略なしで引用し、行番号と役割を添え、最後に論点との接続を1段落で言う

> では、関係するコードを省略なしで見せます。登場するのは2つの関数です。
>
> ## 1. 呼び出し側: `holdRoom`(`createReservationHandler.ts:167–250` あたり)
>
> 会議室予約のメイン処理です。今回の PR が書き換えた `request` の組み立てはこの中にあります。前後を含めて該当部分をそのまま引用します(head の実コード、193〜208行):
>
> ```ts
>   return bookingRepository
>     .postHold(data)                                    // 仮押さえ API を呼ぶ
>     .then(async (result) => {                          // 193行
>       const roomIds = Array.from(
>         new Set(data.slotList.map((el) => el.roomId))
>       );
>       const request = {                                // 197行 ← 論点1で見た組み立て
>         HoldID: result.holdId,
>         ...
>         Note: reservationData.auditLogRef,             // 監査ログのドキュメントパス
>       };                                               // 206行
>       data["ReservationID"] = result.reservationId;    // 207行
>       ...
>       return bookingRepository.postConfirm(data.userId, request);  // ← 組み立てた request をここで渡す
>     })
> ```
>
> ここまでが「`request` を8個のキーで作って、`postConfirm` に渡す」側です。
>
> ## 2. 渡された側: `postConfirm`(`bookingRepository.ts:1003–1022`、**この PR では変更されていない既存コード**)
>
> ```ts
> /**
>  * 予約確定API
>  * @deprecated Use bookingService.confirm
>  */
> // @ts-expect-error TS7006
> async function postConfirm(userId, request) {
>   request["ClientID"] = getSecretByName("BOOKING_CLIENT_ID");         // ← 受け取った request に
>   request["ClientSecret"] = getSecretByName("BOOKING_CLIENT_SECRET"); // ← 3つのキーを
>   request["TenantKey"] = getSecretByName("BOOKING_TENANT_KEY");       // ← 書き足している
>   ...
> ```
>
> ## 論点2はこの2つの関数の関係の話
>
> - ハンドラ(関数1)が作る `request` は **8キー**
> - それを受け取った `postConfirm`(関数2)が、予約サービスの認証情報 **3キーを書き足して 11キー**にしてから予約サービスに送る
>
> 論点1で「`request` に型を付けては」と提案するとき、8キーだけの型を付けると「実際は11キーになる」実態と食い違う——というのが論点2の懸念でした。

**模範2: 論点提示の文体** — 「フォーマットやめて」「文体も揃えて」「コードがあるなら貼る」の3連訂正の後、承認された形。平文で判断を言い、根拠のコードを貼り、締めは求める判断を1つに絞る

> 論点5、コード付きで再掲します。
>
> `createReservation.ts` のキャストはこの PR の趣旨に合っていて、変更を求める理由はありません。ただ摩擦の根本は呼び出し側ではなく `withRequestLogging`(`middleware/requestLogging.ts:12`)のシグネチャです:
>
> ```ts
> // 現状: 素の RequestHandler しか受けないため、絞ったハンドラ側にキャストや抑制が要る
> export function withRequestLogging(handler: RequestHandler): RequestHandler {
>   return (req, res, next) => {
>     logger.info(`${req.method} ${req.path}`);
>     return handler(req, res, next);
>   };
> }
> ```
>
> これをジェネリック化してキャストをラッパー内部の1箇所に集約する形を head に適用して検証しました:(検証済みコード)
>
> 結果、この行のキャストは不要になり、残るエラーは兄弟7箇所(cancelReservation / changeReservation / releaseRoom 等)の `Unused '@ts-expect-error' directive` のみ。ラッパー1箇所+7行削除で同型の8箇所が全部消えます。別 PR の規模です。
>
> この方針でよいかだけ判断をください。

**模範3: 論点のゼロからの説明** — 「この説明と論理展開、提案内容はとてもよかった」と承認された実物。対象の全文引用から始め、コードが実際にやっていることと名前の主張の乖離を示し、既存スレッドとの重複を切り分け、自問チェックに接続して温度感の判断まで導く

> ## 対象: `RoomCalendar.test.tsx` の全文(これで全部です)
>
> ```tsx
> import dayjs from "dayjs";
>
> it("当日の予約がカレンダーに表示される", () => {
>   const today = dayjs("2024-04-01");
>   //   FIXME: 予約 API のモックが動かない
>   //   render(<RoomCalendar date={today} />);
>   expect(today.isValid()).toBe(true);
> });
> ```
>
> このテストがやっていること: 日付を作り、**何も描画せずに**その日付が妥当かを確かめる。本来の目的だった「カレンダーに予約が表示されること」の検証(render 行)は「予約 API のモックが動かない」という FIXME と共にコメントアウトされたまま、少なくとも2年以上経っています。
>
> つまりこのテストが実際に検証しているのは「dayjs が固定の日付文字列をパースできること」— **日付ライブラリ自体の動作**であって、このアプリの何ものでもありません。それでいて名前は「当日の予約がカレンダーに表示される」なので、テスト一覧を見た人には「カレンダー表示は検証済み」という**嘘のシグナル**を発し続けます。
>
> ## この PR との関係
>
> この PR はこの死んだテストを moment から dayjs へ機械的に移行しました。レビュー bot は「日付にタイムゾーンが指定されていない」と指摘し、author は「元々 FIXME で壊れたままの箇所なので最小限にした」と返信済みです。**このやり取りは日付の作り方の話で、テスト自体を残すか消すかは論じられていません**。
>
> ## 論点3が問うこと
>
> 自問チェックの第一問「そもそも無くせないか?」です。2年直されなかった FIXME は直されない見込みが高く、残しても (a) 何も検証しない実行時間、(b) 嘘の名前、(c) 今回のような移行のたびの追随コスト、を払い続けます。ファイルを触っているこの機会に**移行ではなく削除**を提案する価値があると考えます。復活させたくなったら git 履歴にあります。
>
> 温度感は、壊れているわけではないので `[nits]`(削除提案)が適切という判断です。
