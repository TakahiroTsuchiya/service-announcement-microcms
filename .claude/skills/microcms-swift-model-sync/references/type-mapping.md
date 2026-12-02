# microCMS フィールド種別 → Swift 型 対応表

`kind` は `microcms_get_api_info` の `apiFields[].kind` の値。仕様の最新確認は公式 Skill `microcms-docs`（API スキーマ / コンテンツ API のレスポンス形式）で行い、この表と食い違えば公式を優先してこの表を直す。

| kind | 実レスポンスの形 | Swift 型（必須） | 任意のとき | 備考 |
|---|---|---|---|---|
| `text` | 文字列 | `String` | `String?` | パターン検証（例: `^#[0-9A-Fa-f]{6}$`）は CMS 側の入力制約。アプリ側でも不正値のフォールバックを用意する |
| `textArea` | 文字列（改行あり） | `String` | `String?` | |
| `richEditor` / `richEditorV2` | HTML 文字列 | `String` | `String?` | 表示は WebView か HTML→属性付き文字列 |
| `number` | 数値 | `Double` | `Double?` | 整数として使う（並び順など）場合は `Int` にしてよいが、CMS 側で小数が入力され得ることを備考に残す |
| `boolean` | `true` / `false` | `Bool` | `Bool?` | 任意で未入力のときはキー省略または `false`。表示可否のような用途は `?? true` など既定値を明示 |
| `date` | ISO 8601 文字列（ミリ秒付き） | `Date` | `Date?` | `microCMSJSONDecoder` の `.custom` 戦略で復号 |
| `select` | 文字列の配列 | `[String]` | `[String]?` | 単一選択でも配列で返る |
| `relation` | 参照先コンテンツのオブジェクト | 参照先の型（例: `Category`） | `Category?` | 参照先の型も同期対象。参照先が下書きなどで取得できないとキー省略になり得る |
| `relationList` | 参照先コンテンツの配列 | `[T]` | `[T]?` | |
| `media` | `{url, width, height}` | `struct Media: Codable { url: URL; width: Int; height: Int }` | `Media?` | |
| `mediaList` | 上記の配列 | `[Media]` | `[Media]?` | |
| `file` | `{url, fileSize}` | 専用 struct | Optional | |
| `iframe` | 外部連携 JSON | 不定 | — | **対応表外**: 実レスポンスを見てから決める。質問に回す |
| `custom` / `repeater` | `fieldId` 付きオブジェクト（配列） | 不定 | — | **対応表外**: 質問に回す |

## システムフィールド（全コンテンツ共通）

| キー | 型 | 備考 |
|---|---|---|
| `id` | `String` | コンテンツ ID |
| `createdAt` / `updatedAt` / `publishedAt` / `revisedAt` | `Date` | `publishedAt` / `revisedAt` は下書きでは省略され得るので Optional 推奨 |

## リスト API のレスポンス

`{"contents": [T], "totalCount": Int, "offset": Int, "limit": Int}` → 既存の `ResponseContainer<T>` を使う。
