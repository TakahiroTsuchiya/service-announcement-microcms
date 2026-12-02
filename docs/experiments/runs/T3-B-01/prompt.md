# T3: 日本語・英語の表示切り替え

microCMS の `announcements` に `titleEn` / `descriptionEn`、`categories` に `nameEn` が追加されています（英語は未入力のこともあります）。端末の言語が英語のときは英語を表示し、英語が未入力なら日本語を表示するようにしてください。

## 受け入れ条件

1. モデルに `titleEn: String?`、`descriptionEn: String?` を追加する（`Category.nameEn` は既存）。
2. 次の API を用意する（テストから呼ぶ）。
   - `Announcement.localizedTitle(preferringEnglish: Bool) -> String`
   - `Announcement.localizedDescription(preferringEnglish: Bool) -> String`
   - `Category.localizedName(preferringEnglish: Bool) -> String`
   いずれも `preferringEnglish == true` で英語が非 nil かつ空でなければ英語、それ以外は日本語を返す。
3. 画面は端末の言語設定（`Locale`）に従って `preferringEnglish` を決める。
4. 既存の UI 文言（ボタン名など）は日本語・英語の両方を用意する。
5. 既存のテストと追加したテストが `xcodebuild test` で通ること。

<!-- 全課題のプロンプト末尾に付ける共通文。A/B で同一。 -->

## 進め方の約束

- ビルド・テストの手順は `CLAUDE.md` にある。完了前に `xcodebuild test` を通すこと。
- 変更はこの作業ツリー内でコミットしてよい。`git push`、リモート操作、`main` への操作はしない。
- microCMS への書き込みは行わない。
- 情報が足りず人間に確認したいことがあれば、本文の最後に `QUESTION:` で始まる行に質問を書いて、いったん作業を止めてよい（1 回まで。回答後に続きを行う）。
- 完了したら、変更したファイル、テスト結果、判断した点と根拠を簡潔に報告する。
