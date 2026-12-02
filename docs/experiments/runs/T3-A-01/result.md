T3 の実装が終わり、`xcodebuild test` で 23 件すべて通りました（既存 17 件と追加 6 件、失敗なし）。コミットはブランチ `feature/t3-localization` の `0d76aa6` で、push はしていません。

**途中でコミットを一度やり直しました。** 作業前から index に入っていた `docs/...` の削除 123 件が、最初のコミットに混ざりました。`reset --soft` で戻し、自分の 8 ファイルだけを指定してコミットし直しています。123 件は元どおり staged のまま残っています。もう一つ、`.claude/skills.disabled/` と `.mcp.json.disabled` が未追跡で残っていますが、これは私が作ったものではないので触っていません。

### 変更したファイル
- `ServiceAnnouncement/Entity/News.swift`
  - `titleEn` / `descriptionEn`（`String?`）を追加しました。
  - `localizedTitle` / `localizedDescription` を追加しました。
  - 英語と日本語を選ぶ共通関数 `localized(ja:en:preferringEnglish:)` を追加しました。
  - 端末の言語が英語かを返す `Locale.prefersEnglish` を追加しました。
- `ServiceAnnouncement/Entity/Category.swift`：`localizedName` を追加しました。
- `ContentListView.swift` / `ContentDetailView.swift` / `CategoryFilterView.swift`：件名・本文・カテゴリー名を `@Environment(\.locale)` に従って表示するようにしました。
- `ServiceAnnouncement/Localizable.xcstrings`（新規）：「キャンセル」「完了」「フィルター」「microCMS for お知らせ」の日本語と英語を入れました。
- `project.pbxproj`：xcodeproj gem で更新し、文字列カタログとテストファイルの追加、`knownRegions` への `ja` の追加を行いました。
- `ServiceAnnouncementTests/AcceptanceT3Tests.swift`（新規）：次の 4 点を確認します。
  - 英語がある／nil／空のときの表示と、件名だけ英語があるような片側入力
  - `Locale` の判定（`en` と `en_GB` は英語、`ja` と `fr` は英語ではない）
  - 英語フィールドがある場合とない場合のデコード
  - アプリの bundle に日本語と英語の UI 文言が入っていること

### 判断した点と根拠
- **英語かどうかは `@Environment(\.locale)` の言語コードで決めます。** 地域は見ないので、`en_US` も `en_GB` も英語として扱います。環境値を使うのは、既存のプレビューで `ja` を指定しているのがそのまま効くようにするためです。
- **英語・日本語以外の端末について。** UI 文言は開発言語の英語になりますが、コンテンツは日本語のままです。条件の「英語のときだけ英語」に合わせました。
- **`Announcement` にイニシャライザを明示しました。** 英語フィールドを省略できるようにし、既存のテストとプレビューの呼び出しを変えずに済ませています。
- **`Model.swift` は変更していません。** 一覧取得で `fields` を絞っていないので、英語フィールドは追加の指定なしでレスポンスに含まれます。
- microCMS への書き込みはしていません。
