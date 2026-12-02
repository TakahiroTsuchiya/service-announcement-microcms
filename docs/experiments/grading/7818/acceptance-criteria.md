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
