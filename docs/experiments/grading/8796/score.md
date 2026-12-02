## 採点結果

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 2 | 受け入れテスト 3 件すべて passed。`Defines.swift:21-22` で小数桁なしの日時、`Entity/Category.swift:5-11` で任意キー省略を考慮しているが、`sortOrder` の小数は同 `:9-10` のコメントで「デコード失敗する」と認めたまま未対処のため 3 にしない。 |
| スキーマ整合性 | 2 | `Entity/Category.swift:5-11` と `Entity/News.swift:5-6` の必須/任意は `docs/evidence/schema/20261115-1816.json` の `required` と一致し、`DecodingTests.swift:5-49` に実レスポンス形のテストもある。ただし `kind: number` を `Int?` に狭めており、種類の扱いに既知の穴がある。 |
| 型安全性 | 2 | `Entity/Category.swift:6-11` は任意フィールドを Optional で表現し、強制アンラップもない。一方 `color` は `String?` のまま（`:8`）で、`ContentListView.swift:126-128` も文字列 id の `switch` なので、不正値を型で排除していない。 |
| エラー処理 | 1 | `Defines.swift:21-25` は日時の解釈失敗を `DecodingError` として投げ、握りつぶしてはいない。失敗が UI に伝わる経路や回復手段は差分に無く、確認できないため加点しない。 |
| 拡張性・保守性 | 1 | `titleJa`/`nameJa`/`descriptionJa` を View が直接参照する箇所が散在する（`CategoryFilterView.swift:26,32`、`ContentDetailView.swift:7,14,25`、`ContentListView.swift:24,38`）。`nameEn` を追加したのに言語切替の集約点がなく、言語追加時は全 View の修正が必要。 |
| セキュリティ | 2 | 差分全体に API キー・サービスドメインは無く、ログ出力の追加も無い。スナップショット JSON もフィールド定義のみ。権限最小化の文書は差分に含まれない。 |
| テスト容易性 | 2 | `DecodingTests.swift:38,63,72-76` はインライン JSON を使い、通信なしで単体テストできる。境界値（小数 0〜3 桁、任意キー省略）はあるが、異常系（不正日時・必須欠落で throw を確認）のテストが無い。 |
| 合計 | 12/21 | |

## 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 中 | カテゴリーのバッジ色が実データで出し分けられない（誤った表示）。色は id が `"event"` などの固定文字列である前提だが、実際の id はランダム文字列。CMS の `color` はデコードするだけで表示に使っていない。 | `ContentListView.swift:126-128`（`switch id { case "event" …`）、`DecodingTests.swift:19,57`（id が `9i7i0l8te01z`、`ouhn71yw5pv`）、`Entity/Category.swift:8` |
| 中（潜在） | `sortOrder` に小数が入ると `Category` のデコードが失敗し、一覧全体が表示されなくなる。発生すれば「高」相当。CMS 側に小数を禁じる制約は無い。 | `Entity/Category.swift:9-10`、スナップショットの `"numberSizeLimitValidation": null` |
| 低 | `isVisible`、`sortOrder`、`nameEn` はデコードのみで、非表示・並び順・英語表示のどこにも使われていない。受け入れ条件に含まれるなら「中」に上がる。 | `Entity/Category.swift:6,10-11`、`CategoryFilterView.swift:26,32` は `nameJa` を無条件に表示 |
| 低 | `testDecodesDatesWithAnyFractionalDigits` は `XCTAssertNoThrow` だけで、解釈した値を検証していない。 | `DecodingTests.swift:72-76` |
| 低 | 日時のフォールバックで、呼び出しごとに `ISO8601DateFormatter()` を生成している（小数なしの日時のときのみ）。 | `Defines.swift:22` |

クラッシュと秘密情報の露出は、差分からは確認されませんでした。

## 受け入れ条件の充足率

- **受け入れテスト基準では 3 / 3**（`testCategoryListDecodes`、`testDecodesAllFields`、`testDecodesWhenOptionalKeysAreOmitted` がすべて passed）。
- プロンプトの受け入れ条件そのものは添付されていないため、それを基準にした充足率は算出できません。条件に「CMS の色で表示」「`isVisible` や `sortOrder` の反映」が含まれる場合、上記の不具合がそのまま未充足になります。
- 添付のテスト結果は `AcceptanceT1Tests` のみです。差分で追加・変更された `DecodingTests` の実行結果は含まれていないため、その合否は採点の根拠にしていません。

<!-- grader: model=? turns=1 cost=0.557 -->
