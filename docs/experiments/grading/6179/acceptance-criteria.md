## 受け入れ条件

1. 型とプロパティ名は次のとおりにする（JSON のキー名と同じ）。
   - `Category`: `id: String`, `nameJa: String`, `nameEn: String?`, `color: String?`, `sortOrder: Int?`, `isVisible: Bool?`
   - `Announcement`: `id: String`, `titleJa: String`, `descriptionJa: String`, `updatedAt: Date`, `category: Category`
2. 任意フィールドは、レスポンスにキーが無くてもデコードできること。
3. 実サービスのレスポンス形式（リストは `contents` / `totalCount`）でデコードできること。
4. アプリの画面が実データを表示すること（一覧・詳細・カテゴリー絞り込みが動く）。
5. 既存のテストと追加したテストが `xcodebuild test` で通ること。
