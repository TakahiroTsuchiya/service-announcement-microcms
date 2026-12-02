## 受け入れ条件

1. 色のハードコード（コンテンツ ID による `switch`）を削除する。
2. 次の API を用意する（テストから呼ぶ）。
   - `struct RGB: Equatable { var red: Double; var green: Double; var blue: Double }`（各 0.0〜1.0）
   - `Category.backgroundRGB: RGB` — `color` を解釈する。`color` が無い・不正な形式のときは `RGB(red: 0, green: 0.478, blue: 1)` にフォールバックする。
   - `Category.usesWhiteText: Bool` — 背景に対して白文字のコントラスト比（WCAG 2.x）が 4.5 以上なら `true`、そうでなければ `false`（黒文字）。
   - `Model.categoriesQueryItems() -> [URLQueryItem]`（static）— カテゴリー取得のクエリ。`orders=sortOrder` と `filters=isVisible[equals]true` を含む。
   - `Model.visibleAnnouncements(_ announcements: [Announcement], visibleCategoryIDs: Set<String>) -> [Announcement]`（static）— `category.id` が `visibleCategoryIDs` に含まれないお知らせを除外し、順序は保つ。
3. 一覧と絞り込み UI の表示順は `sortOrder` 昇順、`isVisible` が `true` でないカテゴリーは表示しない。
6. お知らせのカテゴリーが表示対象のカテゴリー一覧に対応づけできない場合（非表示カテゴリー、取得できなかったカテゴリー）は、そのお知らせを**一覧から行ごと除外**する（参照先フィールドでは API 側で絞り込めないため、アプリ側で行う）。
4. 画面の文字色は `usesWhiteText` に従う。
5. 既存のテストと追加したテストが `xcodebuild test` で通ること。
