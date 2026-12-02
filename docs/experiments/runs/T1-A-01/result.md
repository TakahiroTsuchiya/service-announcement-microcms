Codable 型を現在のスキーマに合わせ、シミュレータの一覧に実データ 10 件が表示されるところまで確認しました。詳細画面とカテゴリー絞り込みは画面操作では未確認です（ビルドが通ることと、絞り込みクエリが実 API で正しく返ることは確認済み）。

## 変更したファイル（コミット `e7ea3bd`、push なし）
- `ServiceAnnouncement/Entity/Category.swift`: `nameJa`, `nameEn?`, `color?`, `sortOrder?`, `isVisible?` に変更。
- `ServiceAnnouncement/Entity/News.swift`: `titleJa`, `descriptionJa` に変更。
- `ContentListView.swift` / `ContentDetailView.swift` / `CategoryFilterView.swift`: 新プロパティ名に追従。バッジ色は `displayColor` に改名。
- `ServiceAnnouncement/Defines.swift`: 小数部のない日時も受け付けるようにした。
- `ServiceAnnouncementTests/DecodingTests.swift`: 既存テストを新キーに更新し、2 件追加。

## テスト結果
`xcodebuild test`（iPhone 17 / iOS 27.2）は 3 件すべて通過しました。
- `testDecodesAnnouncementListResponse`（既存、新キーに更新）
- `testDecodesCategoryListWithMissingOptionalKeys`（任意キーなし・全キーありの両方）
- `testDecodesDatesWithShortOrNoFraction`

## 判断した点と根拠
- **スキーマの出どころ**: アプリ用の GET 専用キーで実 API を読み取り、`docs/evidence/schema/20261115-1307.json` と照合しました。実データでは `nameEn` がないカテゴリーがあり、`color` は全件で未設定です。
- **バッジ色**: 旧実装は `id` が `"event"` などの固定値である前提でしたが、実 ID はランダム文字列で、新しい `color: String?` と名前も衝突します。そのため CMS の `color`（`#RRGGBB`）を使い、未設定や不正値は青にしました。現状は全カテゴリーが青です。
- **日時**: 実レスポンスは `…41.95Z` のように小数部の末尾ゼロが省かれています。ちょうど 0 ミリ秒のときは小数部ごと消えると推測し（実例は未確認）、1 件でも失敗すると一覧全体が空になるためフォールバックを足しました。
- **`Category` の init**: 任意項目に既定値 `nil` を持つ init を明示しました。プレビューやテストで `Category(id:nameJa:)` と書けるようにするためです。
- **見送ったもの**: `sortOrder` での並べ替え、`isVisible == false` の非表示、`nameEn` の表示は受け入れ条件外なので入れていません。

`docs/experiments/answers/T1.md` と `acceptance/T1` は見ていません。
