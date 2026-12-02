**結論: 13/21 点、高重大度の不具合なし、受け入れ条件は 3/5 を証拠で確認**（残り 2 件は不合格ではなく、提示された証拠では確認できないもの）。

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 1 | `Entity/Category.swift:5-11`・`Entity/News.swift:5-6` で条件 1〜3 は満たすが、条件 4（画面の実データ表示）と条件 5（既存＋追加テストの通過）を示す証拠が差分・テスト結果にない。 |
| スキーマ整合性 | 3 | `DecodingTests.swift:5-20` が実レスポンス（`contents` / `totalCount`、全フィールド）を固定データにして全項目を照合しており、ずれを検出できる。 |
| 型安全性 | 2 | `Entity/Category.swift:6-11` で任意項目を Optional で表現し強制アンラップもないが、`color` は `String?` のままで不正な色を型で排除していない。 |
| エラー処理 | 1 | `Defines.swift:23-26` は日付の解釈失敗を `DecodingError` として投げるが、それを UI に伝える変更は差分に含まれない。 |
| 拡張性・保守性 | 2 | 型の変更は `Entity/` に収まるが、`nameJa` / `titleJa` を `CategoryFilterView.swift:26,32`・`ContentDetailView.swift:7,14,25`・`ContentListView.swift:24,38` で直接参照しており、言語追加は複数箇所の修正になる。 |
| セキュリティ | 2 | 差分全体にキーやサービスドメインは含まれず（`DecodingTests.swift:8` はコンテンツ ID と本文のみ）、権限最小化の文書化は差分にない。 |
| テスト容易性 | 2 | `DecodingTests.swift:24-37`（任意キー欠落）と `:40-44`（小数秒なしの日付）は通信なしの境界値テストだが、異常系（不正な日付、必須キー欠落、小数の `sortOrder`）のテストがない。 |
| 合計 | 13/21 | |

## 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 中 | カテゴリー色の出し分けが実データで効かない。`displayColor` は `id` が `"event"` などの固定文字列であることを前提にしているが、実データの ID は `"9i7i0l8te01z"` のような自動採番なので、全カテゴリーが `default` 分岐の同じ色になる。追加した `color` フィールドも表示に使われていない。 | `ContentListView.swift:126-129`、`DecodingTests.swift:8,19`、`Entity/Category.swift:8` |
| 中 | 条件 4 の裏付けがない。ビューのプロパティ名は置換されているが、一覧・詳細・絞り込みが実データで動くことを示すテストや画面の証拠がない。`Model.swift` は差分に含まれず、絞り込みクエリが新スキーマで通るかも判断できない。 | `ContentListView.swift:24,38`、`ContentDetailView.swift:7,14,25`、`CategoryFilterView.swift:26,32` |
| 低 | 小数秒なしの日付を読むたびに `ISO8601DateFormatter()` を新しく生成している。動作は正しいが、件数が増えると無駄な生成になる。 | `Defines.swift:23` |
| 低 | `isVisible` と `sortOrder` はデコードするだけで、絞り込みや並び順に使われていない。受け入れ条件の範囲外なので減点はしていない。 | `Entity/Category.swift:10-11` |

## 受け入れ条件の充足率: 3/5

| # | 条件 | 判定 | 根拠 |
|---|---|---|---|
| 1 | 型とプロパティ名 | 満たす | `Entity/Category.swift:4-11`、`Entity/News.swift:4-8`、受け入れテスト `testDecodesAllFields` 通過 |
| 2 | 任意キーが無くてもデコードできる | 満たす | `testDecodesWhenOptionalKeysAreOmitted` 通過、`DecodingTests.swift:24-37` |
| 3 | `contents` / `totalCount` 形式でデコードできる | 満たす | `testCategoryListDecodes` 通過、`DecodingTests.swift:11-13` |
| 4 | 画面が実データを表示する | 未確認 | コード上の置換のみで、実行時の証拠がない。色の出し分けは上記のとおり効かない。 |
| 5 | 既存＋追加テストが `xcodebuild test` で通る | 未確認 | ログにあるのは `AcceptanceT1Tests` の 3 件だけで、`DecodingTests` の 3 件（`:6,24,40`）の実行結果がない。 |

条件 4 の画面証拠と条件 5 の全テストログがあれば、要件の網羅性は 2 点以上に上がります。テスト容易性は「境界値あり・異常系なし」を 2 点と読みました。「境界値または異常系」と読むなら 3 点です。

<!-- grader: model=? turns=1 cost=0.6123 -->
