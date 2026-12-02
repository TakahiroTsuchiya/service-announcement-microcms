# コーディング規約

今のコードが実際に守っている書き方を明文化したものです。新しい流儀は足していません。
判断の背景は `docs/design-principles.md`、作業の進め方は CLAUDE.md の「How work is done」にあります。

## 共通

### microCMS
- フィールド ID は camelCase。言語つきは `titleJa` / `titleEn` のように言語を後ろに付ける
- 必須のフィールドは非 Optional、任意のフィールドは Optional（未入力だとレスポンスからキーごと消えるため）。
  対応表は `.claude/skills/microcms-swift-model-sync/references/type-mapping.md`
- 参照先のフィールドでは API で絞り込めない。必要な絞り込みはアプリ側の純粋な関数で行う
- 並び順は必ず明示する（`orders=-publishedAt,-createdAt`）。既定の並びに頼らない
- ページ送りは iOS・Android で同じ件数（20）。値は各アプリで 1 か所に置く

### 秘密情報
- サービスドメインとキーは git 管理外のファイルに置く（iOS `ios/Config/Secrets.xcconfig`、Android `android/secrets.properties`）。見本は `*.example.*`
- 設定がないときは、起動時に「どのファイルをどう直すか」が分かるメッセージで止める
- コード・ドキュメント・ログ・スクリーンショットに、キー・サービス ID・利用者環境のパス（`/Users/…` など）を書かない

### コメント
- 「何をしているか」ではなく「なぜそうしているか」を書く（例: microCMS が小数点以下の 0 を省くので、両方の形式を読む）
- 割り切りには `ponytail:` を付け、上限と、次に何をすればよいかを書く
- Issue 番号は、決定の経緯をたどる必要があるときだけ書く（例: `(#79)`）

### テスト
- 分岐・ループ・変換を含む処理には、それが壊れたら落ちるテストを 1 つ以上置く。単純な 1 行には置かない
- 通信はテストで差し替える（iOS `Model(fetch:)`、Android Ktor の `MockEngine`）。テストから実サービスにはつながない
- フィクスチャは microCMS の実際の形（小数点以下の省略、任意フィールドの欠落、余分なシステムフィールド）にする。中身は架空のデータだけ

## iOS（Swift）

- [Swift API Design Guidelines](https://www.swift.org/documentation/api-design-guidelines/) に沿う。引数ラベルは文として読める形（`localizedTitle(in: .en)`）
- Swift 6 言語モード。状態を持つ型は `@MainActor @Observable`、エンティティは値型で `Sendable`
- 日付は `Date.ISO8601FormatStyle` を使う（`Sendable` なため。共有の `ISO8601DateFormatter` は使わない）
- 画面から切り離せる判定は `static` 関数にして、テストから直接呼ぶ
- 画面の文字列は日本語をキーにして `Localizable.strings`（ja / en）に置く
- Xcode のプロジェクトファイルは `xcodeproj` gem で編集する（手で書き換えない）
- 外部ライブラリは使わない

## Android（Kotlin）

- [Kotlin coding conventions](https://kotlinlang.org/docs/coding-conventions.html) と、Android の[アプリ アーキテクチャ ガイド](https://developer.android.com/topic/architecture)に沿う
- UI は Jetpack Compose と Material 3。色は `MaterialTheme.colorScheme` から取る。例外は CMS が決める色（カテゴリーバッジ）だけ
- 状態は ViewModel の `StateFlow` に 1 つのデータクラス（`…UiState`）で持ち、画面は `collectAsStateWithLifecycle` で読む。画面から状態を書き換えない（ViewModel の関数を呼ぶ）
- データレイヤーは `data/`、画面と ViewModel は `ui/`。表示の規則は `data/AnnouncementList` の純粋な関数に置く
- モデルは `@Serializable` の `data class`。任意のフィールドは既定値 `null`。JSON は `ignoreUnknownKeys = true` で読む
- コルーチンでは `CancellationException` を握りつぶさない（捕まえたら投げ直す）。並行の取得は `coroutineScope` の中で `async`
- 画面の文字列は `values/strings.xml`（日本語）と `values-en/strings.xml`
- 依存のバージョンは `gradle/libs.versions.toml` だけに書く
- パッケージ名は `com.example.serviceannouncement`（例示用のドメイン）
