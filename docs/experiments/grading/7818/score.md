## 採点結果: AcceptanceT3（多言語表示）差分

**15/21 点。条件の充足率は 4/5 です。** 条件 1〜4 は実装で満たしています。条件 5 は、ログの最終行が `** TEST SUCCEEDED **` ですが、差分で追加されたテストがログに 1 件も出てこないため、充足を確認できません。

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 2 | `News.swift:6,8` で `titleEn`/`descriptionEn` を追加し、`News.swift:26-31` と `Category.swift:26-27` で API を用意し、各 View で `locale.prefersEnglish` を使っています。境界ケース（空文字、片側だけ英語、`en_GB`、`fr`）のテストも `AcceptanceT3Tests.swift:18-41` にあり、本来は 3 点相当です。ただし条件 5 を確認できないため 2 点にとどめました。 |
| スキーマ整合性 | 2 | `News.swift:6,8` で英語フィールドを Optional にしており、`AcceptanceT3Tests.swift:44-56` でキーがある場合とない場合のデコードを検証しています。ただしフィクスチャは手書きで、実サービスのスキーマとのずれは検出できません。またこのテストはログに出ておらず、実行も確認できません。 |
| 型安全性 | 2 | `News.swift:36-38` で、英語が nil・空文字のときは Optional の束縛と `isEmpty` で日本語に戻します。`News.swift:43` は文字列ではなく `.english` という型付きの値と比較しています。一方、言語は `Bool`、空文字の除外は実行時の判定なので、型で排除しているとは言えません。 |
| エラー処理 | 2 | `News.swift:37-38` で、英語が欠けていてもフィールドごとに日本語へ戻るので、表示は欠けません。通信エラーの経路はこの差分では変わっておらず、エラー種別ごとの回復手段を評価する材料がありません。 |
| 拡張性・保守性 | 2 | 振り分けの処理は `News.swift:36` の `localized(ja:en:...)` 1 箇所にまとまっています。一方で、汎用のグローバル関数と `Locale` の拡張（`News.swift:36,41-44`）が `News.swift` に置かれ、`Category.swift:27` がそれに依存しています。また `locale.prefersEnglish` を View の 6 箇所で呼んでおり、言語を追加するときは全呼び出し箇所の書き換えが必要です。 |
| セキュリティ | 2 | 秘密情報やログ出力を追加した箇所はありません（差分全体）。キーの権限を最小にする方針の文書化は差分に含まれないため、3 点の根拠がありません。 |
| テスト容易性 | 3 | 振り分けの処理は純粋関数（`News.swift:36`）なので、通信なしでテストできます。nil、空文字、片側だけ英語、地域付きロケール、英語以外のロケールといった境界値のテストもあります（`AcceptanceT3Tests.swift:18-41`）。ハーネス側の T3 受け入れテスト 3 件も、この API で合格しています。 |
| 合計 | 15/21 | |

### 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 中 | **差分で追加したテスト 6 件がログに出てこない。** 差分には `testAnnouncementPrefersEnglishWhenPresent` や `testCategoryLocalizedName` など 6 件がありますが、ログにあるのは `testEnglishPreferredWhenPresent` など名前の違う 3 件だけです。ファイル名・クラス名がハーネスの受け入れテストと同じ `AcceptanceT3Tests` なので、受け入れテストに置き換えられて実行されなかったと見られます。そのため条件 5（追加したテストが通る）を確認できません。 | `AcceptanceT3Tests.swift:4`、ログ |
| 低 | **ボタン名などの UI 文言と、お知らせ本文の言語が食い違うことがある。** UI 文言は Bundle のローカライズで決まり、本文は `Locale.language` で決まるため、判定の経路が 2 つあります。たとえば端末の言語がフランス語だと、本文は日本語になる一方、UI 文言は開発言語（xcstrings の `sourceLanguage` は `en`）に戻る可能性があり、英語と日本語が混ざった画面になります。 | `News.swift:43`、`Localizable.xcstrings:2` |
| 低 | **UI 文言テストがアプリ本体のバンドルに依存している。** `Bundle.main` からアプリ本体の `ja.lproj` / `en.lproj` を探すので、テストをアプリ上で動かす設定（TEST_HOST）でないと失敗します。その設定はこの差分からは確認できません。 | `AcceptanceT3Tests.swift:63` |

### 受け入れ条件の充足率: 4/5

| # | 判定 | 根拠 |
|---|---|---|
| 1 | 満たす | `News.swift:6,8` |
| 2 | 満たす | `News.swift:26-31`、`Category.swift:26-27`。ハーネスの T3 テスト 3 件が合格しています。 |
| 3 | 満たす | `@Environment(\.locale)` を使っています（`ContentListView.swift:5`、`ContentDetailView.swift:4`、`CategoryFilterView.swift:9`）。 |
| 4 | 満たす | `Localizable.xcstrings:4,20,36,52` に日本語・英語の 4 語がそろい、`project.pbxproj` の knownRegions に `ja` が追加されています。ただし既存 View の文言がこの 4 語で全部かどうかは、差分からは確認できません。 |
| 5 | 確認できず | T1・T2・T3 の受け入れテストは合格しています。しかし既存の `DecodingTests` と `CategoryDisplayTests`、および差分で追加した 6 件はログにありません。 |

追加した 6 件が実行されて合格したことをログで確認できれば、条件 5 は満たしたことになり、網羅性とスキーマ整合性はそれぞれ 3 点に上がる見込みです（合計 17/21）。

<!-- grader: model=? turns=1 cost=0.3898 -->
