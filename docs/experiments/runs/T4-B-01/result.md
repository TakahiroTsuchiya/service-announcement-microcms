固定表示に対応し、`xcodebuild test` は既存・追加あわせて 30 件すべて通りました（`** TEST SUCCEEDED **`）。ブランチ `feature/t4-pinned-announcements` に 1 コミットしています。push はしていません。

## 変更したファイル
- `ServiceAnnouncement/Entity/News.swift`: `Announcement` に `isPinned: Bool?` を追加
- `ServiceAnnouncement/Model.swift`
  - 固定されたお知らせを、通常の一覧とは別に 1 回のリクエストで取得するようにした（`filters=isPinned[equals]true`、`limit=100`）。初回表示と引っ張って更新のときに、他の取得と並行して取りに行く。
  - `visibleAnnouncements` の並びを「固定 → 固定以外」に変更。どちらもこれまでの API の順のまま。一覧のほうにも同じお知らせが入っていれば、二重には出さない。
- `ServiceAnnouncement/ContentListView.swift`: 固定中の行の日付の横にピンのアイコン（`pin.fill`）を表示。VoiceOver では「固定中 / Pinned」と読み上げる。
- `ServiceAnnouncement/ja.lproj/Localizable.strings`, `en.lproj/Localizable.strings`: 文言「固定中」を追加
- `ServiceAnnouncementTests/PinnedAnnouncementTests.swift`（新規）、`DecodingTests.swift`（文言の一覧に「固定中」を追加）、`project.pbxproj`（新しいテストを `xcodeproj` gem で登録）

## 判断した点と根拠
- **項目名**: MCP（読み取りのみ）でスキーマを確認しました。`isPinned` は boolean、任意入力、初期値は false です。`isPinned[equals]true` で絞り込めることも、実データ（固定 1 件）で確かめました。
- **固定分を別に取得した理由**: 並べ替えを読み込み済みの行だけで行うと、固定したお知らせが後ろのページにある場合、そのページを読むまで先頭に来ません。別に取得すれば最初から先頭に出せます。サーバー側で `orders=-isPinned` を指定する方法は、固定以外の並び順が今と変わるおそれがあるので使いませんでした。
- **カテゴリーの絞り込み**: 固定分は全件を取得し、絞り込みはアプリ側で行います。カテゴリー条件と組み合わせると、microCMS の filters でかっこを使った優先順位の指定が必要になりますが、その対応が確認できていないためです。カテゴリーを表示しない設定（`isVisible`）の判定も、これまでと同じ処理を固定分にも通しています。
- **ページ送り**: 次のページを読むタイミングと位置（offset）は、これまでどおり通常の一覧の件数で決まります。固定分が二重に数えられることはなく、表示件数が増えないページは自動で次を読みに行く既存の仕組みがそのまま働きます。
- **未設定・項目なし**: `isPinned` がない場合や null の場合は固定なしとして扱います（デコードのテストあり）。

## 注意点
- 固定分の取得は 1 ページ（最大 100 件）だけです。運用が 1〜2 件の想定なので十分と判断しました。
- 作業前から、この作業ツリーには `docs/` 以下を削除する変更がステージ済みで入っていました。今回のコミットには含めておらず、手も付けていません。
