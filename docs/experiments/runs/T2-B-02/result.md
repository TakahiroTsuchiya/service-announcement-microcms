T2 の実装が終わり、`xcodeboard test` ではなく `xcodebuild test` で既存 6 件と追加 5 件の計 11 件がすべて通りました。この作業ツリーでコミット済みで、push はしていません。

**変更したファイル**
- `ServiceAnnouncement/Entity/Category.swift`
  - `RGB` 型を追加しました。
  - `backgroundRGB` は `^#[0-9A-Fa-f]{6}$` に合わない値や値が無いときに `RGB(0, 0.478, 1)` を返します。
  - `usesWhiteText` は WCAG 2.x の相対輝度で白文字のコントラスト比を出し、4.5 以上なら `true` です。
- `ServiceAnnouncement/Model.swift`
  - `categoriesQueryItems()` と `visibleAnnouncements(_:visibleCategoryIDs:)` を追加しました。
  - カテゴリーの取得は `categoriesQueryItems()` を使うように変えました。
  - 一覧に出す行は、取得したカテゴリー一覧にカテゴリー ID があるお知らせだけです（`visibleContents`）。
- `ContentListView.swift` / `ContentDetailView.swift`
  - バッジの背景は `backgroundRGB`、文字色は `usesWhiteText` に従います。
  - 一覧は `visibleContents` を表示します。
- `ServiceAnnouncementTests/CategoryDisplayTests.swift`（新規）を追加し、`xcodeproj` gem でテストターゲットに登録しました。

**判断した点と根拠**
- **色のハードコード**：作業開始の時点で、カテゴリー ID による `switch` はもうありませんでした。代わりに `displayColor` が独自に HEX を解釈していたので、`backgroundRGB` を使う形に一本化しました。
- **白文字の判定**：同梱スキル `category-color-contrast` は「白と黒のうち比が大きい方」を採用します。課題の条件は「白で 4.5 以上なら白」なので、課題に合わせました。
  - 例えば `#767676` は白 4.54、黒 4.62 です。課題の条件では白、スキルでは黒になります。
  - 境界の値（`#767676` と `#777777`）はテストで確認しています。
- **ページ送りの基準**：取得の offset は、除外する前の件数で数えています。除外後の件数で数えると、次のページを取るときにずれるためです。
- **非表示だけのページ**：1 ページ全部が非表示カテゴリーだと、一覧に新しい行が出ず、次のページの読み込みが始まりません。表示できる行が 1 件以上増えるか最後のページに着くまで、続けて取得するようにしました。
  - カテゴリーの取得自体に失敗したときはこの続けての取得をせず、一覧は空になります（受け入れ条件 6 のとおり）。
- **`nonisolated`**：`Model` は `@MainActor` なので、そのままではテストから同期的に呼べず、コンパイルエラーになりました。追加した 2 つの static 関数は状態を持たないので `nonisolated` にしました。
- **並び順と表示可否**：カテゴリーの並び順と非表示の除外は API のクエリで行い、アプリ側では並べ替えも除外もしていません。
- **コミットの範囲**：作業ツリーには最初から、`docs/` などの削除がステージされていました。これには触らず、変更した 6 ファイルだけを指定してコミットしました。
