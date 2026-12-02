# #131 修正前後（2026-11-19）

各画像は **左 = 修正前（develop bf6d611）、右 = 修正後**。iPhone Duo シミュレーター（iOS 27.2、Xcode 27.2）。人間が Device Hub で姿勢を変えて画面を操作し、AI が `xcrun simctl io <udid> screenshot --display=<外側/内側の UUID>` で撮影した。記事は「Our Year-End Sale Has Started」、表示は英語。

| 画像 | 姿勢 | 結果 |
|---|---|---|
| `closed-landscape-detail.png` | 閉じる（横、外側の画面） | 修正前は本文の左端がタイトル・カテゴリーより右。修正後は揃う |
| `open-rotated-detail.png` | 開いたまま回転（内側、縦長） | 同上 |
| `open-rotated-filter.png` | 同上、絞り込みシート | シートの中身・配置は同じ（変更なし）。差は時計・ホームバー・ボタンの縁の描画と、日本語のカテゴリー名の字形（修正前は日本語、修正後は英語でアプリを起動したため） |
