# service-announcement-ios-microcms-template（2026 改訂版）

[English](README.md) | **日本語**

microCMS で管理するお知らせを一覧表示する SwiftUI アプリ（iOS 18.7.12+ / macOS 14.8.9+、Swift 6）。外部ライブラリなし。macOS ターゲットはビルドが通ることだけ確認しています（画面の確認は iOS のみ）。

同じ microCMS のサービスを使う **Android 版**（Kotlin・Jetpack Compose・Material 3、Android 11 以上）も `android/` にあります。

[TomoyaOnishi/service-announcement-ios-microcms-template](https://github.com/TomoyaOnishi/service-announcement-ios-microcms-template)（2023、MIT）をもとに、カテゴリーの色・並び順・表示可否と英語表示を **CMS 側で変えられる**ようにしたものです。

| 日本語 | 英語 | Dark |
|---|---|---|
| <img width=240 src="docs/evidence/screenshots/final/list-ja-light.png"> | <img width=240 src="docs/evidence/screenshots/final/list-en-light.png"> | <img width=240 src="docs/evidence/screenshots/final/list-ja-dark.png"> |

## できること

- お知らせの一覧・詳細、ページ送り、カテゴリーでの絞り込み
- カテゴリーの名前・色・並び順・表示可否を **管理画面だけで変更**（アプリの再ビルド不要。反映は次の再取得時）
- 背景色の明るさに応じてバッジの文字を白／黒に切り替え（WCAG のコントラスト比）
- 端末が英語なら英語、スペイン語ならスペイン語の件名・本文・カテゴリー名とボタンを表示。スペイン語が未入力なら英語、英語も未入力なら日本語
- お知らせを一覧の先頭に固定（`isPinned`）
- 再取得: 起動時、一覧を下に引っ張ったとき、前面に戻ったとき、失敗後の「再読み込み」
- 読み込み中・取得失敗・0 件の表示
- 画面の広さに合わせた表示: iPhone は 1 列、iPad と開いた iPhone Duo（折りたたみ）は一覧と詳細の 2 列（`NavigationSplitView`）。iPhone Duo は閉じる（縦・横）・開く・開いたまま回転をシミュレーターで確認（[記録](docs/evidence/screenshots/ios-issue-119/README.md)）

## セットアップ

1. microCMS で API を 2 つ作る（リスト形式）。**`categories` を先に**作る（`announcements` が `categories` を参照するため）。「APIの作成」でエンドポイントと型を決め、「APIスキーマを定義」の画面の「ファイルインポートする場合はこちらから」で `schemas/categories.json`、続けて `schemas/announcements.json` を読み込む（空の新規サービスで動作確認済み、2026-11-20。記録: `docs/evidence/microcms/20261120-empty-service-import.md`）。項目の意味は下の表
2. （任意）サンプルデータを入れる。各 API のコンテンツ一覧の「インポートする」で、`samples/categories.csv` を読み込み、**完了してから** `samples/announcements.csv` を読み込む（`categories` の取り込み中に始めると失敗する）。インポート画面で登録後の状態を「下書き」か「公開」から選べるので、**「公開」を選ぶ**（下書きは API から見えず、アプリに表示されない）。お知らせ 10 件のうち「障害発生のお知らせ」が固定表示になる
3. GET 権限だけの API キーを作る
4. 設定ファイルを作る

   ```bash
   cp ios/Config/Secrets.example.xcconfig ios/Config/Secrets.xcconfig
   # MICROCMS_SERVICE_DOMAIN と MICROCMS_API_KEY を書き換える（このファイルは git 管理外）
   ```

5. ビルドとテスト

   ```bash
   xcodebuild -project ios/ServiceAnnouncement.xcodeproj -scheme ServiceAnnouncement \
     -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO test
   ```

API キーはアプリに埋め込まれ、取り出せます。**必ず GET 権限だけ**のキーを使ってください。

### Android 版

Android Studio で `android/` を開くか、次のコマンドで動かします（JDK 17 以上、Android SDK が必要）。

```bash
cp android/secrets.example.properties android/secrets.properties
# MICROCMS_SERVICE_DOMAIN と MICROCMS_API_KEY を書き換える（このファイルは git 管理外。iOS と同じ GET 権限だけのキー）
cd android && ./gradlew testDebugUnitTest installDebug
```

| 項目 | 内容 |
|---|---|
| UI | Jetpack Compose、Material 3（Android 12 以上はダイナミックカラー）、ダークテーマ。広い画面（タブレット・開いた折りたたみ端末・横向き）では一覧と詳細を並べる（Material 3 adaptive） |
| 構成 | 公式の「アプリ アーキテクチャ ガイド」に沿って、UI レイヤー（ViewModel ＋ StateFlow）とデータレイヤー（Repository）に分ける |
| 通信 | Ktor Client ＋ ContentNegotiation（kotlinx.serialization） |
| 機能 | iOS 版と同じ（一覧・詳細・絞り込み・ページ送り、色・並び順・表示可否、日本語・英語・スペイン語、先頭固定、引っ張って更新・前面に戻ったときの再取得） |

## Claude Code と microCMS MCP（任意）

リポジトリの `.mcp.json` は、キーを書かずに環境変数を参照します。Claude Code を起動する前に定義してください。

```bash
export MICROCMS_SERVICE_ID=xxxx          # https://xxxx.microcms.io の xxxx
export MICROCMS_MCP_API_KEY=xxxxxxxx     # AI 用キー（アプリ用とは別）
```

| キー | 権限 |
|---|---|
| アプリ用 | コンテンツ API の GET だけ（アプリに埋め込まれ、取り出せるため） |
| AI 用 | コンテンツ API の GET と、マネジメント API「API 情報の取得」。AI に訳を下書きとして書かせるときだけ PATCH を足し、終わったら外す |

- `.claude/settings.json` で、AI が使える microCMS MCP のツールを絞っています。許可は読み取り 6 種と、下書き専用の書き込み `microcms_update_content_draft_only` だけ。ほかの書き込み 12 種とメンバー情報の取得 2 種は拒否します（拒否したツールは AI から見えません）。
- Claude Code の設定で止められるのは MCP のツールだけです。AI 用キーに PATCH がある間は、Bash の `curl` などから公開中の内容を書き換えられてしまいます。PATCH を作業中だけ付けるのはそのためです。Hobby プランは API キーが 2 つまでなので、書き込み用のキーを別に作れません。

`.claude/skills/` の Skills は、リポジトリで Claude Code を開くと使えます。

| Skill | 頼み方の例 | microCMS への書き込み |
|---|---|---|
| `microcms-schema-inspect` | 「スキーマとアプリのモデルがずれていないか確認して」 | なし |
| `microcms-swift-model-sync` | 「新しいフィールドを Swift のモデルに追加して」 | なし |
| `microcms-query-check` | 「この filters と orders が正しいか見て」 | なし |
| `category-color-contrast` | 「カテゴリーの色で文字が読みにくいものはない？」 | なし |
| `microcms-l10n-audit` | 「スペイン語の翻訳漏れを数えて」 | なし |
| `microcms-translate-draft` | 「スペイン語の翻訳漏れを調べて、下書きに入れて」 | 空の翻訳欄を**下書き**に書く。公開は人が管理画面で行う |

## 言語を足す

スペイン語はこの手順で足しました。

1. 管理画面で、`announcements` に `title<Xx>`（テキスト）・`description<Xx>`（テキストエリア）、`categories` に `name<Xx>`（テキスト）を、どれも任意で追加する。スキーマを書き出して `schemas/` を置き換える。`samples/` の CSV にも同じ位置に空の列を足す（列数がスキーマと合わないとインポートが失敗する）
2. アプリに言語を足す
   - iOS: `Entity/News.swift` の `ContentLanguage` に case を足し、`localized` に引数を、`Locale.contentLanguage` に分岐を足す。各モデルに欄を足す。`<xx>.lproj/Localizable.strings` を作り、プロジェクトへの登録と `knownRegions` への追加は xcodeproj gem で行う
   - Android: `data/Models.kt` の `ContentLanguage` と `of`、`localized`、各モデルの欄。`res/values-<xx>/strings.xml` を作る（`generateLocaleConfig` で、アプリごとの言語設定に自動で加わる）
   - 欄が空のときに何語で出すかを `localized` で決める（スペイン語は英語、英語も空なら日本語）
3. 訳を入れる。Claude Code に「<言語>の翻訳漏れを調べて、下書きに入れて」と頼み、管理画面で下書きを確認して公開する。記録: `docs/evidence/translate-draft-20261120/`

## microCMS のスキーマ

### `categories`（リスト形式）

| フィールド ID | 種類 | 必須 | 説明 |
|---|---|---|---|
| `nameJa` | テキスト | ○ | カテゴリー名 |
| `nameEn` | テキスト | | 英語名（空なら日本語） |
| `nameEs` | テキスト | | スペイン語名（空なら英語、英語も空なら日本語） |
| `color` | テキスト | | `#RRGGBB`。入力規則に正規表現 `^#[0-9A-Fa-f]{6}$` を推奨（不正な値は管理画面で弾かれる）。未設定・不正なら青（システムブルー） |
| `sortOrder` | 数値 | | 小さい順に並ぶ |
| `isVisible` | 真偽値 | | `true` のカテゴリーだけ表示。未設定は非表示 |

### `announcements`（リスト形式）

| フィールド ID | 種類 | 必須 | 説明 |
|---|---|---|---|
| `titleJa` | テキスト | ○ | 件名 |
| `descriptionJa` | テキストエリア | ○ | 本文 |
| `titleEn` | テキスト | | 英語の件名（空なら日本語） |
| `descriptionEn` | テキストエリア | | 英語の本文（空なら日本語） |
| `titleEs` | テキスト | | スペイン語の件名（空なら英語、英語も空なら日本語） |
| `descriptionEs` | テキストエリア | | スペイン語の本文（空なら英語、英語も空なら日本語） |
| `category` | コンテンツ参照（`categories`） | ○ | 表示中のカテゴリーに属さないお知らせは一覧に出ない |
| `isPinned` | 真偽値 | | オンのお知らせは一覧の先頭に固定し、ピンを表示する |

カテゴリーの判定はコンテンツ ID の文字列に依存しません。ID は自動生成のままで構いません。

## 構成

| パス | 内容 |
|---|---|
| `ios/ServiceAnnouncement/Model.swift` | 取得・ページ送り・絞り込み・状態（`@MainActor @Observable`） |
| `ios/ServiceAnnouncement/Entity/` | `Announcement`・`Category`・`ResponseContainer`（Codable） |
| `ios/ServiceAnnouncement/Defines.swift` | 設定値の読み込み、日付デコーダー |
| `ios/ServiceAnnouncementTests/` | デコード、色とコントラスト、表示判定、多言語、取得・ページ送り・絞り込み（通信はスタブ） |
| `android/app/src/main/java/.../data/` | モデル（kotlinx.serialization）、取得（Ktor）、一覧の表示ルール |
| `android/app/src/main/java/.../ui/` | ViewModel、Compose の画面、M3 テーマ |
| `android/app/src/test/` | デコード、色とコントラスト、表示判定、ページ送り（Ktor の MockEngine） |
| `schemas/`・`samples/` | iOS・Android 共通の microCMS スキーマとサンプルデータ |
| `.claude/skills/` | Claude Code 用の Agent Skills（スキーマ差分、Swift モデル同期、クエリ検査、コントラスト、翻訳漏れ検査、翻訳の下書き） |
| `docs/` | 開発記録（実験・意思決定・証拠） |

## 開発の記録

このリポジトリは Qiita Advent Calendar 2026（microCMS）の記事のために、Claude Code・microCMS MCP・Agent Skills を使って改修しました。

- MCP・Skills あり／なしの A/B 比較: `docs/experiments/results.md`
- CMS 変更の反映実証（8 シナリオ、再ビルド 0 回）: `docs/evidence/demo-d/README.md`
- AI の提案と人間の判断: `docs/decisions/`

`docs/` の中の「PR #NN」「Issue #NN」は、開発に使った非公開リポジトリの番号です。このリポジトリからはリンクできません。
公開版には、AI 向けの作業メモ（`CLAUDE.md`）と A/B 試行の生ログ（`docs/experiments/runs/*/session.jsonl`）を含めていません。各試行の要約（`run.md`・`result.md`・差分・テスト結果）と採点は含みます。

## ライセンス

MIT（`LICENSE.txt`）。元のテンプレートの著作権表示を含みます。`.claude/skills/microcms-docs`・`microcms-guide` は [microcmsio/skills](https://github.com/microcmsio/skills) からの同梱です（`.claude/skills/LICENSE-microcmsio-skills.txt`）。
