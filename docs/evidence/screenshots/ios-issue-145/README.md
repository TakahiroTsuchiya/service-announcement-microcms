# #145 P4 iOS のスペイン語対応（2026-11-20）

シミュレーターは iOS 27.2（Xcode 27.2）。アプリを `-AppleLanguages "(<言語>)"` で起動し、AI が `xcrun simctl io <udid> screenshot` で撮影した。microCMS のスペイン語欄（`titleEs`・`descriptionEs`・`nameEs`）は追加したばかりで、まだ空。

| 画像 | 内容 |
|---|---|
| `iphone-es-before-after.png` | iPhone 17、スペイン語。**左 = 変更前（develop 15ab946）、右 = 変更後**。変更前は、アプリにスペイン語がないので英語で表示していた。変更後は、ボタンや見出し（`es.lproj`）がスペイン語になる。件名・カテゴリー名は、スペイン語欄が空なので英語（英語も空なら日本語）。表示順は「スペイン語 → 英語 → 日本語」 |
| `ipad-es.png` | iPad Pro 13 インチ（M5）、スペイン語、変更後。2 列表示の「Selecciona un aviso」（お知らせを選んでください） |

## 日本語・英語が変わっていないこと

変更前と変更後で、一覧（iPhone 17・iPad Pro 13 インチ）を日本語と英語で撮って比べた（ffmpeg の `psnr`）。違いは画面下の取得時刻と、iPad のステータスバーの Wi-Fi アイコンだけだった。下端の 7%（取得時刻の行）を除くと、iPhone の日本語・英語と iPad の英語は 1 画素も違わない（PSNR inf）。iPad の日本語は Wi-Fi アイコンだけが違う。
