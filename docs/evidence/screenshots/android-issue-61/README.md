# Android 版の画面確認（#61、2026-11-19）

## 撮影条件

| 項目 | 値 |
|---|---|
| ビルド | develop（d52f1f9）、Debug（`./gradlew :app:assembleDebug`） |
| エミュレーター | 37.2.13、AVD Pixel 5 / Android 11（API 30, google_apis arm64）、`-no-window -no-snapshot`（ウィンドウありだと落ちる、#61） |
| 広い画面 | `adb shell wm size 2560x1600`・`wm density 320`（撮影結果は 2160x1600） |
| 言語 | 英語（端末の既定）、日本語（`persist.sys.locale ja-JP`） |
| 外観 | `adb shell cmd uimode night no / yes` |
| ステータスバー | SystemUI のデモモード（9:41、電池 100%） |
| 取得 | `adb exec-out screencap -p`、長辺 1200px に縮小 |

画面に API キー・サービスドメインは出ない。コンテンツは架空のサンプルのみ。

## 結果

| 確認したこと | 画像 | 結果 |
|---|---|---|
| 一覧（英語）。英語が空の記事・カテゴリーは日本語で出る | `list-en-light.png` | OK |
| 詳細（英語） | `detail-en-light.png` | OK |
| 引っ張って更新（インジケーターが出て、終わると消える） | `pull-en-light.png` | OK |
| 失敗表示（通信を切って起動） | `failed-en-light.png` | OK |
| 前面に戻ったときの再取得: 失敗表示のままホームへ → 通信を戻す → アプリに戻るだけで（再読み込みを押さずに）一覧が出る | `resume-after-failed-en-light.png` | OK |
| 日本語での日付の書式（`2026/11/15 13:07`、24 時間） | `list-ja-light.png` | OK |
| ダークモード（一覧・詳細） | `list-ja-dark.png`、`detail-ja-*.png` | OK |
| 広い画面の 2 ペイン（未選択・選択、ライト・ダーク） | `twopane-*.png` | 表示・選択は OK。**ペインの隙間と未選択ペインが灰色（ウィンドウの背景）→ #128** |

気づいた点（不具合ではない）: 詳細本文の `**` はそのまま出る。iOS も `Text(String)` で Markdown を解釈しないので両 OS 同じ。本文はテキストエリアで、リッチテキストではない。
