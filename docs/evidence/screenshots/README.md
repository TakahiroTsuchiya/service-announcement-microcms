# スクリーンショットの撮影条件（固定）

| 項目 | 値 |
|---|---|
| デバイス | iPhone 17 シミュレーター（UDID はローカル環境依存のため記載しない） |
| OS | iOS 27.2 |
| Xcode | 27.2 |
| 外観 | Light と Dark を同一データ・同一画面で 1 組 |
| ステータスバー | `xcrun simctl status_bar override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4` |
| 文字サイズ | 既定（Large） |
| 言語 | 日本語（T3 以降は英語も 1 組） |
| ビルド | `CODE_SIGNING_ALLOWED=NO`、Debug |
| 取得コマンド | `xcrun simctl io <udid> screenshot <file>.png` |

## データセット

| 名前 | 内容 | 使用した画面 |
|---|---|---|
| empty | 検証用サービスの API 作成直後、コンテンツ 0 件 | `before/before-empty-*.png` |
| newschema | サンプルデータ投入後（categories 4 件、announcements 10 件、新スキーマ）。旧アプリではデコード失敗で一覧が空 | `before/before-newschema-*.png` |

画面に API キー・サービス ID は出ない。コンテンツは架空のサンプルのみ。
