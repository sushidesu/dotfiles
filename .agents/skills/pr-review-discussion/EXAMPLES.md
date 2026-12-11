# 模範例

承認・投稿済みコメントを、題材だけ架空のもの(会議室予約アプリ)に置き換えて再構成したもの。文体・構成・分量・リンクの付け方は実物のまま。文体・構成・分量の基準はこれらに合わせる。草案を書く直前に読む。
例1〜3は [nits]、例4は [want]。バグ指摘の模範はまだ無く、実例が承認されたら、同じように題材を架空のものに置き換えて追加する。

**例1: 規約の提案** — 書き方 2・4・7 の適用例

> [nits]
>
> トップレベルの describe にはテスト対象の関数名をそのまま書きたいです:
>
> ```ts
> describe("createReservation", () => {
> ```
>
> `cancelReservationHandler` / `listRooms` / `updateRoom` など関数名を書く前例が多数あり、テスト対象が grep できて、実装の文言に依存せず安定します。「何をするか」の記述は it 側の仕事に寄せたいです。同じ文章様式の既存ファイル(changeReservation / extendReservation / releaseRoom、checkIn 系)は別途対応とし、この PR ではこのファイルだけで OK です。
>
> 補足: describe を関数名にすると、1本目の it の「createReservation関数の」が重複になります。あわせて「処理が成功する」は何が起きるかを言っていないので、挙動の記述に直したいです:
>
> ```ts
> it("会議室の予約が成功し、予約データを保存する", async () => {
> ```

**例2: 削除の提案** — 書き方 6・8・9 の適用例

> [nits]
>
> この `| undefined` の型と「応答未設定のメール API が呼ばれました」の throw は、[指摘④](https://github.com/<owner>/<repo>/pull/<N>#discussion_r<id>)で削除した [`mockMailClient` ラッパ](https://github.com/<owner>/<repo>/blob/<sha>/src/interface/http/createReservationHandler.testHelpers.ts#L107-L117)の名残ではないでしょうか。ラッパは optional 引数をそのまま対応表に流し込んでいたため値が undefined になり得ましたが、削除後に undefined を渡す呼び出し元は無く、現在の呼び出し18箇所はすべて string / Error です。使う手段のない分岐なので、型を `string | Error` に絞って分岐ごと削除したいです。
>
> 「この API は叩かれない想定」を表現したい場合は、キーを対応表に書かなければ「未対応のメール API URL」の throw が同じ仕事をしますし、より明示するなら `expect(mailPostMock).not.toHaveBeenCalled()` が使えます。
>
> 1点注意で、このパッケージは `noUncheckedIndexedAccess` が有効なので、throw を消すだけだと `responsesByUrlSuffix[matched]` の型に undefined が残って通りません。キーと値を一度に取る形への書き換えとセットでどうぞ:
>
> ```ts
> export function mockMailClientByUrl(responsesByUrlSuffix: {
>   [urlSuffix: string]: string | Error;
> }) {
>   ...
>   const entries = Object.entries(responsesByUrlSuffix);
>   ...
>   postMock.mockImplementation((url: string) => {
>     const entry = entries.find(([suffix]) => url.endsWith(suffix));
>     if (entry === undefined) {
>       throw new Error(`mockMailClientByUrl: 未対応のメール API URL です: ${url}`);
>     }
>     const [, response] = entry;
>     ...
> ```

**例3: 実装者に委ねる** — 書き方 5・6 の適用例

> [nits]
>
> buildReqRes の返り値を呼び出しのたびに rename して受けるのは無駄に感じます。この付け替えはこのファイルで7回繰り返されていて、既存テストも含めると12ファイル・ほぼ全35箇所が同じことをしています。さらに rename の命名自体も不整合です(オブジェクトは `mockReq` と接頭辞、関数は `statusMock` と接尾辞)。
>
> 解消の方向は2つあると思っていて、どちらにするかはお任せします:
>
> **案A: ヘルパーが最初から rename 済みの名前を返す**
>
> ```ts
> return { mockReq, mockRes, mockNext, statusMock, sendMock };
> ```
>
> 名前が全ファイルで強制的に統一される。ただしヘルパーを変えた時点で既存の分割代入はすべてコンパイルエラーになるので、12ファイル・35箇所の機械的置換が同時に必要です(この PR でやるか、ヘルパー変更ごと別 PR に切り出すか)。接頭辞/接尾辞をどちらに統一するかの判断も要ります。
>
> **案B: rename をやめて素の名前で受ける(cancelReservationHandler.test.ts の既存方式)**
>
> ```ts
> const { req, res, status, send } = buildReqRes<...>({ ... });
> await createReservation(req, res);
> expect(status).toHaveBeenCalledWith(200);
> ```
>
> ヘルパー変更なしで、この PR はこのファイルの7箇所だけで完結します。buildReqRes 由来のものはすべて mock なので、名前の mock はテスト文脈では情報をほぼ足していない、という立場です。既存ファイルの rename 解消は別途で OK。

**例4: 対応してほしい提案** — 書き方 3・14・15 の適用例

> [want]
>
> ここは `as unknown as` への置換ではなく、変更前の `// @ts-expect-error TS2345` のまま残しませんか。どちらにしても型検査が働かないのは同じです。むしろ `@ts-expect-error` のままの方が、非互換が解消されたとき unused エラーになって除去を促してくれるので良いです。キャストは不要になっても残り続けます。
>
> そのうえで、この非互換自体は根本解消できるので、別 PR での対応を提案します。原因は「`middlewareReservationValidation` が reservationId をセットしてから呼ばれる」という前提を、ハンドラが `locals: { reservationId: number }` という引数の型で要求していることなので、前提をハンドラ冒頭の検査に変えれば、非互換は発生源ごと消えます:
>
> ```ts
> // createReservationHandler.ts — locals を拡張していた interface Response を削除して:
> /**
>  * middlewareReservationValidation が res.locals にセットした reservationId を検査付きで取り出す
>  */
> function getEstablishedReservationId(res: express.Response): number {
>   const reservationId = res.locals.reservationId;
>   if (typeof reservationId !== "number") {
>     throw new Error("reservationId is not established by middlewareReservationValidation");
>   }
>   return reservationId;
> }
>
> export async function createReservation(req: Request, res: express.Response) {
>   const reservationId = getEstablishedReservationId(res);
>   ...
> }
> // holdRoom / saveReservation / confirmAvailability / writeConflictLog の res も express.Response に広げる
> ```
>
> ```ts
> // createReservation.ts
> withRequestLogging(createReservation)
> ```
>
> ただしこの形は typeof 検査と throw パスが増えるぶん厳密には挙動に触れるので、「型のみ・挙動同値」の本 PR ではなく別 PR が適当と考えました。
