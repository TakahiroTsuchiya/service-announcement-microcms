固定表示に対応し、`xcodebuild test` は 28 件すべて成功しました。変更は 1 コミット（`0b60b16`、detached HEAD 上）にまとめています。

**項目名の確認:** 項目名は依頼文に書かれていなかったため、アプリ用の GET キーで本番の `announcements` を読み取って確認しました（書き込みはしていません）。項目は boolean の `isPinned` で、現在は 10 件中 1 件が固定されています。その 1 件は、通常の並び順では最後尾にあります。

**変更したファイル**
- `ServiceAnnouncement/Entity/News.swift`: `isPinned: Bool?` を追加しました。項目がない場合や null の場合は「固定なし」として扱います（条件 3）。
- `ServiceAnnouncement/Model.swift`
  - `Model.visibleAnnouncements(_:visibleCategoryIDs:)`: 非表示カテゴリーを除いたあと、固定を先頭に並べます。固定同士・非固定同士の順は変えていません（条件 1、4）。
  - 固定のお知らせは `isPinned[equals]true` で別に取得し、`pinnedAnnouncements` に入れます。
  - 一覧では、ページ側に同じものがあれば重複を除き、カテゴリーの絞り込みもアプリ側でかけています。
- `ServiceAnnouncement/ContentListView.swift`: 固定中の行の日付の横に 📌（`pin.fill`）を表示します。VoiceOver では「固定」/「Pinned」と読み上げます（条件 2）。
- `ServiceAnnouncement/en.lproj/Localizable.strings`、`ServiceAnnouncement/ja.lproj/Localizable.strings`: 「固定」を追加しました。
- `ServiceAnnouncementTests/CategoryDisplayTests.swift`: テストを 3 件追加しました（並び順、デコード、別取得分と絞り込みの組み合わせ）。
- `ServiceAnnouncementTests/DecodingTests.swift`: 文言キーを完全一致で確認する既存テストに「固定」を加えました。

**判断した点と根拠**
- **固定を別に取得する理由:** 読み込み済みのページ内で並べ替えるだけだと、2 ページ目以降にある固定記事は、スクロールするまで先頭に出ません。実データでも固定記事は最後尾にあります。運用で 1〜2 件の想定なので、追加のリクエスト 1 回で済みます（条件 4）。
- **ページ送りへの影響を避ける:** 固定分は `contentsResponse` に混ぜず、別に持っています。ページ送りは読み込んだ件数を次の取得位置に使うため、混ぜるとずれるからです。
- **固定の取得に失敗した場合:** 一覧全体をエラーにはせず、固定なしとして扱います。この場合も、読み込み済みの範囲では固定が先頭に来ます。
- **カテゴリー条件はアプリ側でかける:** 固定の取得にはカテゴリー条件を付けていません。`[or]` と `[and]` を組み合わせたときの優先順位を確認しておらず、件数も少ないためです。
- **テストの置き場所:** 新しいファイルを作ると Xcode のプロジェクトファイルの編集が必要になるため、既存のテストファイルに追記しました。

**作業前からあった状態:** 作業ツリーには、`.claude/skills` や `docs/evidence` などの削除が最初から入っていました（staged と unstaged の両方）。これらには触れていません。コミットには上の 7 ファイルだけを指定しています。
