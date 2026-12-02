T3 は完了です。端末の言語が英語ならお知らせ・カテゴリー名・ボタン名などが英語で表示され、英語が未入力のときは日本語を表示します。`xcodebuild test` は **TEST SUCCEEDED** で、既存 17 件と追加 3 件の計 20 件がすべて通りました。この作業ツリー内でコミット済みで、push はしていません。

## 変更したファイル
- **`Entity/News.swift`**: `titleEn: String?` と `descriptionEn: String?` を追加しました。`localizedTitle` / `localizedDescription` と、英語・日本語を選ぶ共通関数、`Locale` から英語かどうかを判定する処理もここにあります。既存の呼び出しが壊れないよう、英語の引数は省略できるようにしました。
- **`Entity/Category.swift`**: `localizedName(preferringEnglish:)` を追加しました。
- **画面 3 つ**（`ContentListView` / `ContentDetailView` / `CategoryFilterView`）: 日本語を直接表示していた箇所を、上の関数経由に置き換えました。
- **`en.lproj` / `ja.lproj/Localizable.strings`**: 新規作成。「キャンセル」「完了」「フィルター」と画面タイトルの 4 つです。プロジェクト設定に `ja` を加え、`xcodeproj` gem で登録しました。
- **`ServiceAnnouncementTests/DecodingTests.swift`**: テストを 3 件追加しました（英語欄の読み込み、英語が nil・空のときの日本語表示、文言の英日両方の有無）。

## 判断した点と根拠
- **スキーマの確認**: microCMS から読み取りだけで定義を確かめ、`titleEn`（text）と `descriptionEn`（textArea）がどちらも任意項目であることを確認しました。
- **言語の決め方**: 画面は `@Environment(\.locale)` の言語が英語かどうかで決めています。iOS ではこの値がアプリで実際に使われる言語になるため、本文とボタン名の言語がずれません。プレビューの `.environment(\.locale, ...)` もそのまま効きます。
- **`ja` の登録が必要だった理由**: 開発言語が `en` なので、`ja` を追加しないと日本語の端末でも英語表示になってしまいます。
- **コミットの範囲**: 作業開始前から `docs/` 以下の削除がステージされていました。これはコミットに含めず、そのまま残しています。
- **未実施**: 実機・シミュレーターでの画面確認はしていません。英語の画面タイトルは仮に「microCMS Announcements」としたので、必要なら差し替えてください。
