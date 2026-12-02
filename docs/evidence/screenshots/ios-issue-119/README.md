# iPhone Duo の各姿勢（#119、2026-11-19）

## 撮影条件

| 項目 | 値 |
|---|---|
| ビルド | develop（bf6d611）、Debug、`CODE_SIGNING_ALLOWED=NO` |
| 端末 | iPhone Duo シミュレーター（iOS 27.2、Xcode 27.2 の Device Hub で起動） |
| 操作 | 人間が Device Hub の画面下のボタンで姿勢を変え、画面を操作（`simctl` には開閉・回転・タップがない） |
| 撮影 | AI が `xcrun simctl io <udid> screenshot --display=<UUID>`。外側（1398×2034）と内側（2007×2853）の画面を別々に撮る。長辺 1200px に縮小 |
| 姿勢の確認 | 開閉は SpringBoard のログ `hinge became stable`、回転は `[Interface Orientation]`。閉じている間は内側、開いている間は外側が真っ黒（輝度の最大値 16） |
| 言語 | UI は英語（端末の設定）、日付は日本の書式。日本語のカテゴリー名・件名は英語が未入力のもの |

画面に API キー・サービスドメインは出ない。コンテンツは架空のサンプルのみ。

## 結果

| 画像 | 姿勢・画面 | 結果 |
|---|---|---|
| `closed-portrait-list.png` | 閉じる（縦、外側）・一覧 | 1 列。ツールバーのボタンは右側に縦に並ぶ（iOS 27.1 以降の配置） |
| `closed-landscape-list.png` | 閉じる（横、外側）・一覧 | 1 列 |
| `closed-landscape-detail.png` | 閉じる（横、外側）・詳細 | 開いたときに選んだ記事がそのまま出る。本文の位置のずれは #131 |
| `open-list.png` | 開く（内側、横長）・一覧 | 2 列。右は「Select an announcement」（#118） |
| `open-rotated-list.png` | 開いたまま回転（内側、縦長） | 一覧は隠れ、左上のボタンだけ。`NavigationSplitView` の既定（iPad の縦と同じ）。**人間の決定で既定のまま** |
| `open-rotated-sidebar.png` | 同上、左上のボタンを押す | 一覧が重なって出る |
| `open-rotated-select-overlay.png` | 同上、行を選ぶ | 後ろの詳細は切り替わるが、重なった一覧は閉じない（既定の動き） |
| `open-rotated-detail.png` | 同上、一覧を閉じる | 詳細を全幅で表示。本文の位置のずれは #131 |
| `open-rotated-filter.png` | 同上、絞り込みシート | OK |

修正前後の比較（#131）: `../ios-issue-131/`
