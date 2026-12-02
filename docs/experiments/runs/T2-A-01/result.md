T2 を実装し、`xcodebuild test` は 12 件すべて成功しました（既存 6 件 + 追加 6 件）。実機の microCMS に対する画面確認はしていません。

## 変更したファイル
- `ServiceAnnouncement/Entity/Category.swift` — `RGB`、`backgroundRGB`、`usesWhiteText` を追加
- `ServiceAnnouncement/Model.swift` — `categoriesQueryItems()`、`visibleAnnouncements(_:visibleCategoryIDs:)`、表示用の `visibleCategories` / `visibleAnnouncements`、ページング補充を追加
- `ServiceAnnouncement/ContentListView.swift`、`ContentDetailView.swift` — 一覧と絞り込み UI を表示対象のみに変更、文字色を `usesWhiteText` に従わせた
- `ServiceAnnouncementTests/CategoryDisplayTests.swift` — 新規テスト（`project.pbxproj` には `xcodeproj` gem で登録）

コミットは detached HEAD 上に 1 件で、上記 6 ファイルだけをパス指定で入れました。push はしていません。

## 判断した点と根拠
- **色のハードコード**: ID による `switch` は開始時点で既に無く、`displayColor` が `color` を直接解釈していました。これを `backgroundRGB` 経由に置き換えています。
- **不正な色の判定**: `#` + 16 進 6 桁に厳密一致しないものはすべてフォールバックにしました。従来の実装は `#+12345` のような値を有効な色として通していたためです。前後の空白や末尾改行、`#F80` もフォールバックになります。
- **フォールバック色の文字は黒**: `RGB(0, 0.478, 1)` に対する白文字のコントラスト比は約 4.0 で 4.5 に届かないため、仕様どおり黒文字になります。色未設定のカテゴリーは従来の白文字から見た目が変わります。
- **並び順と表示可否**: 並び順は API の `orders=sortOrder` に任せ、アプリ側では再ソートしていません。`isVisible` だけはアプリ側でも `== true` を確認しています。
- **カテゴリー取得に失敗した場合**: 表示対象が空になるため、条件 6 のとおりお知らせは 1 件も表示されません。
- **ページングの補充（依頼外の追加）**: 行を除外すると、1 ページ分がすべて非表示カテゴリーだった場合に「最後の行が表示されたら次を取得」が発火せず止まります。表示行が増えるか全件取得するまで次ページを取り続ける処理を入れました。この部分はネットワーク依存のためテストはありません。
