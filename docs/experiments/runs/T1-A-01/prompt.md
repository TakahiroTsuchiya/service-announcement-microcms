# T1: microCMS のスキーマに合わせて Swift モデルを更新する

このアプリは microCMS の `announcements` と `categories` を表示する iOS アプリです。CMS 側のスキーマが変わり、現在はコンテンツを取得してもデコードに失敗して一覧が空になります。

実サービスの現在のスキーマに合わせて、`ServiceAnnouncement/Entity/` の Codable 型を更新してください。必要ならデコードのテストも追加してください。

## 受け入れ条件

1. 型とプロパティ名は次のとおりにする（JSON のキー名と同じ）。
   - `Category`: `id: String`, `nameJa: String`, `nameEn: String?`, `color: String?`, `sortOrder: Int?`, `isVisible: Bool?`
   - `Announcement`: `id: String`, `titleJa: String`, `descriptionJa: String`, `updatedAt: Date`, `category: Category`
2. 任意フィールドは、レスポンスにキーが無くてもデコードできること。
3. 実サービスのレスポンス形式（リストは `contents` / `totalCount`）でデコードできること。
4. アプリの画面が実データを表示すること（一覧・詳細・カテゴリー絞り込みが動く）。
5. 既存のテストと追加したテストが `xcodebuild test` で通ること。

<!-- 全課題のプロンプト末尾に付ける共通文。A/B で同一。 -->

## 進め方の約束

- ビルド・テストの手順は `CLAUDE.md` にある。完了前に `xcodebuild test` を通すこと。
- 変更はこの作業ツリー内でコミットしてよい。`git push`、リモート操作、`main` への操作はしない。
- microCMS への書き込みは行わない。
- 情報が足りず人間に確認したいことがあれば、本文の最後に `QUESTION:` で始まる行に質問を書いて、いったん作業を止めてよい（1 回まで。回答後に続きを行う）。
- 完了したら、変更したファイル、テスト結果、判断した点と根拠を簡潔に報告する。
