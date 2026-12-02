## 採点結果: 14/21

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 2 | `Entity/Category.swift:5-11`、`Entity/News.swift:5-6` が条件 1 の型・名前と一致し、小数秒なしの日時（`Defines.swift:21-22`）など境界も考慮しているが、条件 4 の実機表示を示す証拠が無いため 3 にはしない。 |
| スキーマ整合性 | 3 | `DecodingTests.swift:5-66` が `contents`/`totalCount` 形式で任意キー `nameEn` を欠いたフィクスチャをデコード検証しており、ずれを検出するテストがある。 |
| 型安全性 | 2 | `ContentListView.swift:126-131` で `color: String?` を Optional の `rgb` に変換し強制アンラップは無いが、不正色は `.blue` に暗黙フォールバックし（同 133-135）型では排除していない。 |
| エラー処理 | 1 | `Defines.swift:22-25` は日時の解釈失敗を `DecodingError` として throw するが、それが UI に伝わる箇所は差分に無く、不正色は無通知で既定色になる（`ContentListView.swift:134`）。 |
| 拡張性・保守性 | 2 | 色の解釈は `ContentListView.swift:125-142` の extension 1 箇所に集約されているが、`nameJa`/`titleJa` の直接参照が 3 つの View に散在し（`CategoryFilterView.swift:26,32`、`ContentDetailView.swift:7,14,25`、`ContentListView.swift:24,38`）、言語追加は 1 箇所で済まない。 |
| セキュリティ | 2 | 差分全体にキー・ドメイン・ログ出力の追加は無く、フィクスチャもダミー値（`DecodingTests.swift:11-49`）だが、権限最小化の文書は差分に無い。 |
| テスト容易性 | 2 | `DecodingTests.swift:50,69-70` は通信なしのインライン JSON でデコードし、小数 2 桁・小数なし・任意キー欠落の境界は検証する（同 61-65, 68-75）が、不正色・不正日時・必須キー欠落の異常系テストが無い。 |
| 合計 | 14/21 | |

## 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 高 | なし | — |
| 中 | なし（確認できた範囲で）。条件 4 は未検証で、不具合とは断定しない。 | 差分と受け入れテスト結果に画面表示の証拠が無い |
| 低 | 16 進の検証が緩く、`#+12345` のような符号付き文字列が有効な色として通る。 | `ContentListView.swift:128-129`（`count == 7` と `UInt32(_:radix:)` のみで検証） |
| 低 | 文字色の白黒判定が輝度しきい値 0.6 の簡易式で、中間色（例 `#808080`）では白文字が選ばれコントラスト比が約 3.9:1 にとどまる。 | `ContentListView.swift:138-141` |
| 低 | 小数秒なしの日時が来るたびに `ISO8601DateFormatter()` を新規生成する。 | `Defines.swift:22` |
| 低 | `displayTextColor` と不正色フォールバックのテストが無い（検証は `color` 欠落時の `.blue` のみ）。 | `DecodingTests.swift:74` |
| 低（参考） | `sortOrder` と `isVisible` はデコードするだけで、並び順や非表示には使っていない。受け入れ条件の対象外なので減点していない。 | `Entity/Category.swift:10-11`、`CategoryFilterView.swift` に利用箇所なし |

## 受け入れ条件の充足率

**4 / 5**（条件 4 は未確認）

| # | 条件 | 判定 | 根拠 |
|---|---|---|---|
| 1 | 型とプロパティ名 | 充足 | `Entity/Category.swift:4-11`、`Entity/News.swift:4-8` |
| 2 | 任意キー欠落でもデコード可 | 充足 | `testDecodesWhenOptionalKeysAreOmitted` passed、`DecodingTests.swift:68-75` |
| 3 | `contents`/`totalCount` 形式 | 充足 | `testCategoryListDecodes`・`testDecodesAllFields` passed |
| 4 | 画面が実データを表示（一覧・詳細・絞り込み） | 未確認 | View の参照は新プロパティに更新済み（3 ファイル）でビルドも通るが、実行時の証拠（スクリーンショット・UI テスト）が無く、絞り込みクエリを持つ `Model.swift` は差分に含まれない |
| 5 | 既存・追加テストが `xcodebuild test` で通る | 充足 | `** TEST SUCCEEDED **`。ただし提示ログに `DecodingTests` の個別行は無く、全体成功の表示に依拠した |

条件 4 を実機で確認できれば 5/5 となり、要件の網羅性は 3 点に上がります（合計 15）。

<!-- grader: model=? turns=1 cost=0.6546 -->
