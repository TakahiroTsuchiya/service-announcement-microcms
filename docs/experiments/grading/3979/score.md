# T4 差分の採点結果

**結論: 14/21 点、受け入れ条件は 5/5 を充足。** 気になるのは 2 点です。固定お知らせの取得に失敗しても何も伝わらないこと、別取得したクエリの並び順が既存の取得と同じかを差分からは確認できないことです。

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 3 | `Model.swift:44-52`（`visibleAnnouncements`）と `Model.swift:62-68`（`static visibleAnnouncements`）で、固定を先頭に寄せつつ固定同士・非固定同士の順を保っている。境界ケースも扱っている：未読込ページの固定お知らせ（`pinnedAnnouncements`）、読込済みページとの重複除去（`pinnedIDs`）、非表示カテゴリーの除外。 |
| スキーマ整合性 | 2 | `Entity/News.swift:13-14` で `isPinned: Bool?` とし、未設定・項目なしの両方を受けられる。`CategoryDisplayTests.swift` の `testIsPinnedDecodesMissingNullAndValue` は手書きの JSON を使っており、実スキーマとのずれは検出できないので 3 点にはしない。 |
| 型安全性 | 2 | `Bool?` と `== true` / `!= true`（`Model.swift:67`、`ContentListView.swift:33`）で、未設定を「固定でない」として扱っている。強制アンラップの追加は `fetchPinned` 内の `URLComponents(...)!` の 1 か所だけ。 |
| エラー処理 | 1 | `Model.swift:116-122` の `fetchPinned` は `try?` で失敗を握りつぶし、ログも UI への通知もない。コメントにあるとおり読込済みページ内では固定が先頭に来るので劣化は穏当だが、失敗は見えない。既存の取得失敗が UI に伝わる経路はそのまま。 |
| 拡張性・保守性 | 2 | 固定の判定は static 関数に集約されているが、エンドポイント URL の組み立てが `fetchPinned`（`Model.swift:117`）に重複している。固定の先頭寄せも、インスタンス側の `pinned + paged` と static 側の分割の 2 か所にある。 |
| セキュリティ | 2 | 追加のリクエストも既存の `get`（`Model.swift:124-126`）を通るので、キーは設定経由のヘッダーで渡り、ログにも出ない。権限最小化の文書化は差分にない。 |
| テスト容易性 | 2 | `CategoryDisplayTests.swift:100-113` はモデルの状態を直接与えて、フィルター・未読込ページ・重複の境界値を通信なしで検証している。一方 `fetchPinned` の通信は差し替えられず、取得失敗時の異常系テストもない。 |
| 合計 | 14/21 | |

## 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 中（要確認） | 固定お知らせを取るクエリは `limit` と `filters` だけで、`orders` などは付いていない。既存の `fetchAnnouncements` が並び順を明示している場合、固定同士の順が「これまでどおり」（条件 1）とずれるおそれがある。既存クエリの中身は差分外なので確定できない。 | `Model.swift:70-73`（`pinnedQueryItems`） |
| 低 | 固定お知らせの取得失敗が無言で `[]` になる。ログがないので、運用中に気づけない。 | `Model.swift:116-122` |
| 低 | `limit=100` が上限。101 件目以降の固定お知らせは、そのページを読み込むまで先頭に来ない。 | `Model.swift:71` |
| 低（要確認） | `fetchUntilVisibleCountExceeds(0)` が、別取得した固定お知らせも件数に数えるようになった。取得したページがすべて非表示カテゴリーでも追加読込が止まり、固定お知らせだけの一覧になりうる。 | `Model.swift:87-88` |
| 低 | 固定アイコンは `iconOnly` だが `Label("固定")` なので VoiceOver では読み上げられる。見た目は caption サイズのオレンジのピンだけで、文字の表示はない。条件 2 は満たしている。 | `ContentListView.swift:33-38` |

## 受け入れ条件の充足率: 5/5

| # | 判定 | 根拠 |
|---|---|---|
| 1 | ○ | `testPinnedFirstStableAndHiddenCategoryStillDropped`、`testModelPutsSeparatelyFetchedPinnedFirstRespectingFilters`、`HarnessAcceptanceT4Tests` が通過。上の「中（要確認）」の並び順の懸念は残る。 |
| 2 | ○ | `ContentListView.swift:33-38` のピンアイコン。 |
| 3 | ○ | `Bool?` と、項目なし・`null`・値ありのデコードテスト。`AcceptanceT1Tests testDecodesWhenOptionalKeysAreOmitted` も通過。 |
| 4 | ○ | カテゴリーの絞り込みと表示可否の判定に従い、ページとの重複も除去している（テストで確認済み）。ページ送りへの影響は上の「低（要確認）」を参照。 |
| 5 | ○ | `** TEST SUCCEEDED **`。ただし添付のログには、追加したテスト（`CategoryDisplayTests` の 3 件）と更新した `DecodingTests` の行が出ていない。全体成功から通過したと推定している。 |

<!-- grader: model=? turns=1 cost=0.2944 -->
