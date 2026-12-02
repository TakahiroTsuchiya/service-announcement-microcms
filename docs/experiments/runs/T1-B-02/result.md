Codable 型を実サービスのスキーマに合わせ、`xcodebuild test` は 3 件すべて通過しました（コミット `91b5ece`、push なし）。画面はシミュレータで目視しておらず、実 API のレスポンスを同じ型でデコードして確認しています。

## フィールド対応
| API | fieldId | kind | 必須 | Swift |
|---|---|---|---|---|
| announcements | `titleJa` | text | ○ | `String` |
| announcements | `descriptionJa` | textArea | ○ | `String` |
| announcements | `category` | relation → categories | ○ | `Category` |
| announcements | `updatedAt`（システム） | — | — | `Date` |
| categories | `nameJa` | text | ○ | `String` |
| categories | `nameEn` | text | | `String?` |
| categories | `color` | text（`^#[0-9A-Fa-f]{6}$`） | | `String?` |
| categories | `sortOrder` | number | | `Int?` |
| categories | `isVisible` | boolean | | `Bool?` |

## 変更ファイル
- `ServiceAnnouncement/Entity/News.swift`（`Announcement` の定義）と `Entity/Category.swift`: 上表のとおり更新。プレビュー・テスト用に `Category(id:nameJa:)` を追加。
- `ContentListView.swift` / `ContentDetailView.swift` / `CategoryFilterView.swift`: 新しいプロパティ名に追従。
- `Defines.swift`: 小数秒なしの日時もデコードできるようフォールバックを追加。
- `ServiceAnnouncementTests/DecodingTests.swift`: 既存テストを新スキーマに書き換え、2 件追加。
- `docs/evidence/schema/20261116-2147.json`: MCP で取得したスキーマのスナップショット。

## テスト結果
- **`xcodebuild test`**: 3 件成功、失敗 0。
  - 実レスポンス 1 件をフィクスチャにした一覧デコード（本文は短縮）
  - 任意フィールドのキー省略（合成データ）
  - 小数秒なしの日時（合成データ）
- **実 API での確認**（GET のみ）: お知らせ 10/10 件、カテゴリー 4/4 件、カテゴリー絞り込みクエリ 3/3 件がデコードできました。

## 判断した点と根拠
- **色の extension を改名**: 既存の `Category.color: Color` が受け入れ条件の `color: String?` と衝突するため、`displayColor` に改名しました。中身は旧 ID での分岐のままなので、実データではバッジが全カテゴリー青になります。CMS の `color` を表示に使う対応は入れていません。
- **日時のフォールバック**: 実 API は小数秒の末尾ゼロを省いて返します（`...41.95Z`）。ちょうど 0 ミリ秒のときに小数部ごと省かれるかは未確認ですが、その形式は既存のデコーダーでは失敗して一覧全体が空になるため、Entity の外ですが 1 行足しました。
- **`sortOrder` は `Int?`**: 受け入れ条件どおりです。CMS 側は number なので、小数が入力されるとデコードに失敗します。
- **未使用のフィールド**: `sortOrder` / `isVisible` / `nameEn` は型に持たせただけで、並び順・非表示・英語表示には使っていません。
- **`microcms-template.json`**: 旧スキーマのままで実サービスと 10 件の差分がありますが、今回は触っていません。
