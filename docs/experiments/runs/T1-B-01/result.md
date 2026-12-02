Codable 型を実サービスのスキーマに合わせ、`xcodebuild test` は 3 件すべて成功、シミュレータの一覧にも実データ 10 件が出ています。詳細画面とカテゴリー絞り込みは UI 操作では確認していません（ビルド成功と、アプリと同じ絞り込みクエリを API に投げて 5 件返ることまで）。

コミットは `769cdad`（detached HEAD、push なし）です。

## 変更したファイル
- `ServiceAnnouncement/Entity/Category.swift`: `nameJa`, `nameEn?`, `color?`, `sortOrder?`, `isVisible?`
- `ServiceAnnouncement/Entity/News.swift`: `titleJa`, `descriptionJa`
- `ServiceAnnouncement/Defines.swift`: 小数秒なしの日時も受け付けるフォールバックを 1 行追加
- `ContentListView.swift` / `ContentDetailView.swift` / `CategoryFilterView.swift`: 新プロパティ名への追従、プレビューの修正、`Category.color: Color` を `badgeColor` に改名
- `ServiceAnnouncementTests/DecodingTests.swift`: 既存テストを実レスポンスのフィクスチャに差し替え、2 本追加
- `docs/evidence/schema/20261115-1816.json`: MCP で取得したスキーマスナップショット（13:07 版と同一内容）

## テスト結果
- `testDecodesAnnouncementListResponse`: 実レスポンス 1 件（本文は短縮）を `contents` / `totalCount` 形式でデコード
- `testDecodesCategoriesWithAndWithoutOptionalFields`: 任意キーが無い行と、全キーありの合成行
- `testDecodesDatesWithAnyFractionalDigits`: 小数秒 0〜3 桁の日時

## 判断した点と根拠
- **必須/任意**: MCP の `get_api_info` の `required` に従い、受け入れ条件の型と一致しました。実レスポンスでも未入力の任意フィールドはキーごと省略されています（`color` は全カテゴリーで未入力）。
- **`sortOrder: Int?`**: 受け入れ条件どおり `Int` です。CMS 側は小数入力を禁止していないため、小数が入るとそのカテゴリーを含むレスポンス全体のデコードが失敗します。
- **任意プロパティは `var … = nil`**: プレビューなどで `Category(id:nameJa:)` と書けるようにするためです。
- **日時**: 実データの `updatedAt` は `…41.95Z` と末尾ゼロが省かれていました。これは既存のデコーダで通りますが、小数秒なしの形式は失敗したので Entity 外の `Defines.swift` を直しました。小数秒なしが実際に返るかは未確認で、予防的な修正です。
- **`badgeColor` への改名**: 新しい `color: String?` と既存の SwiftUI 用 `color: Color` が名前衝突したため、改名だけ行いました。
- **色・並び順・非表示は未反映**: 依頼の範囲外なので、取得した `color` / `sortOrder` / `isVisible` は表示に使っていません。カテゴリー ID がランダム文字列になったため、バッジは全カテゴリー青です。
- **`microcms-template.json` は旧スキーマのまま**: 実サービスと 10 件の差分がありますが、今回は触っていません。
