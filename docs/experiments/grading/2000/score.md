**結論: 14/21 点。重大度「高」の不具合はなし、受け入れテストは 3/3 合格です。** ただしプロンプトの受け入れ条件本文は添付されていないため、充足率はテスト結果でしか数えられません。

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 2 | 受け入れテスト 3 件すべて passed。`Defines.swift:21-22`（小数部なし日時）と `ContentListView.swift:128-129`（不正色は青）で境界も扱うが、`Category.swift:9-10` の `sortOrder` / `isVisible` は差分内のどの View でも使われておらず 3 点にはしない。 |
| スキーマ整合性 | 3 | `Category.swift:5-10` は `nameJa` 必須・他は任意で、`testDecodesAllFields` / `testDecodesWhenOptionalKeysAreOmitted` が合格。`DecodingTests.swift:42-60` に任意キー欠落の形を固定するテストがあり、ずれを検出できる。 |
| 型安全性 | 2 | `Category.swift:6-10` は任意項目を Optional で表現し、本体コードに強制アンラップはない。色は `String?` のままで `ContentListView.swift:128-129` の実行時パースと既定値に頼っており、不正値を型で排除していない。 |
| エラー処理 | 1 | `Defines.swift:25` は日時不正で `DecodingError` を投げるが、それが UI に届く経路は差分に含まれず確認できない。`ContentListView.swift:128-129` は不正色を黙って青にする。 |
| 拡張性・保守性 | 2 | フィールド追加は `Category.swift:3-20` に閉じている。一方、言語追加では `CategoryFilterView.swift:26,32`、`ContentDetailView.swift:7,14,25`、`ContentListView.swift:24,38` の `…Ja` 直書き 7 箇所を直す必要があり、1 箇所では済まない。 |
| セキュリティ | 2 | 差分全体にキー・サービスドメイン・ログ出力の追加はなく、`DecodingTests.swift:46-47` のフィクスチャもダミー値のみ。権限最小化の文書化は差分にないため 3 点にはしない。 |
| テスト容易性 | 2 | `DecodingTests.swift:42-60,63-66` は通信なしのインライン JSON で、任意キー欠落と小数部短縮・なしの境界値を検証している。異常系（不正色、不正日時、必須キー欠落）と `displayColor` のテストはない。 |
| 合計 | 14/21 | |

## 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 中（条件付き） | `isVisible` と `sortOrder` をデコードするだけで、非表示カテゴリの除外も並び順の反映もしていない。プロンプトがこれを要求していれば条件未達、要求していなければ「低」。 | `Category.swift:9-10`。`CategoryFilterView.swift` の差分は `nameJa` への置換のみ。 |
| 低 | 色パースが符号付き文字列を受け入れる。`UInt32(_:radix:)` は先頭の `+` を許すため、`"#+12345"` は青にならず別の色になる。 | `ContentListView.swift:128-129` |
| 低 | CMS の任意色の上に白文字を固定しており、明るい色（例: `#FFFF00`）ではバッジが読みにくい。 | `ContentListView.swift:29-30`、`ContentDetailView.swift:19-20` |
| 低 | 不正な色は黙って青になり、検出する手段がない。`displayColor` のテストもない。 | `ContentListView.swift:126-129` |
| 低 | 小数部なしの日時を読むたびに `ISO8601DateFormatter()` を新規生成する。 | `Defines.swift:22` |
| 低 | `nameEn` はデコードのみで未使用。表示は `…Ja` 固定。 | `Category.swift:6` |

## 受け入れ条件の充足率

- **受け入れテスト基準: 3 / 3**（`testCategoryListDecodes`、`testDecodesAllFields`、`testDecodesWhenOptionalKeysAreOmitted`）。
- **プロンプトの受け入れ条件基準: 算定不可。** 条件本文が採点材料に含まれていません。本文に表示順や非表示の反映が含まれる場合、上記「中」の不具合の分だけ充足率が下がり、要件の網羅性は 1 点になります。

<!-- grader: model=? turns=1 cost=0.554 -->
