## 採点結果

| 観点 | 点 | 根拠（ファイル:行 と 1 文） |
|---|---|---|
| 要件の網羅性 | 3 | 必須 API はすべて揃っています（Category.swift:24-28 `RGB`、:32-41 `backgroundRGB`、:44-49 `usesWhiteText`、Model.swift:20-26 `categoriesQueryItems`、:29-31 `visibleAnnouncements`）。加えて、表示対象のお知らせが 0 件のページが続いても自動で次を読み込みます（Model.swift:50-53, 98-102）。全角数字や符号付きの 16 進は拒否し（Category.swift:34）、`response.contents.isEmpty` で終了するので無限ループもしません（Model.swift:102）。 |
| スキーマ整合性 | 2 | クエリは `orders=sortOrder` と `filters=isVisible[equals]true` で、課題が示すフィールド名と一致します（Model.swift:23-24）。テストは決め打ちの文字列を比べているだけで（CategoryDisplayTests.swift:31-35）、実スキーマとのずれを検出する仕組みはありません。 |
| 型安全性 | 2 | 不正な色は `backgroundRGB` が常に既定色へ落とすので、表示側に不正値は届きません（Category.swift:33-36）。ただし `color` は `String?` のままで、`RGB` も 0〜1 の範囲を型で保証していないため 3 点には届きません（Category.swift:24-28）。 |
| エラー処理 | 1 | 失敗時は `print` するだけで、画面には何も伝わりません（Model.swift:43-45, 89-91, 104-105）。カテゴリー取得に失敗すると `visibleContents` が空になり、「お知らせが 0 件」と見分けがつきません（Model.swift:14-16）。 |
| 拡張性・保守性 | 2 | 色の解釈は Entity に、表示対象の判定は static 関数にまとまっていて、View は `displayColor` と `textColor` を使うだけです（ContentListView.swift:127-132, ContentDetailView.swift:20）。一方で、ページ送りの条件がモデルの読み込みループ（Model.swift:98-102）と View の `onAppear`（ContentListView.swift:44-46）の 2 か所に分かれています。 |
| セキュリティ | 2 | キーは既存の設定経由で付けており（Model.swift:76 以降は既存の `microCMSAPIKey` を利用）、ログに出す処理も新たに増えていません。ただし、権限を最小にする方針を書いた文書は差分に含まれていません。 |
| テスト容易性 | 2 | 純粋関数については境界値と異常系をテストしています（CategoryDisplayTests.swift:16 の不正形式 8 種、:26-27 の 4.5 前後 `#767676`/`#777777`、:43 の空集合）。一方、新たに追加した `fetchUntilVisible` と `fetchNextNews` のループは `URLSession` に直接依存していて、通信を差し替えられないため検証されていません（Model.swift:50-53, 98-102）。 |
| 合計 | 14/21 | |

## 不具合一覧

| 重大度 | 内容 | 根拠 |
|---|---|---|
| 中 | **カテゴリー取得に失敗すると一覧が空になり、理由も表示されません。** 取得できなかったカテゴリーのお知らせを除外するのは条件 6 どおりですが、カテゴリー取得そのものが失敗すると全件が消え、`print` だけで終わります。 | Model.swift:14-16, 89-91 |
| 中（条件付き） | **同じページを二重に追加するおそれがあります。** `fetchUntilVisible` は 2 か所から呼ばれます。両方が並行して動き、かつ 1 ページ目に表示対象がない場合、同じ `offset` を読んだまま `await` をまたぐため、同じページが二重に追加され、ID が重複した行ができます。呼び出し元が並行実行しているかは差分からは確認できません。 | Model.swift:46, 92, 98-101 |
| 低 | **カテゴリーは最大 100 件しか取得しません。** 表示対象のカテゴリーが 100 件を超えると、101 件目以降に属するお知らせが除外されます。 | Model.swift:22 |

## 受け入れ条件の充足率

**6 / 6**

1. 色のハードコードの削除：充足と判定しました。差分には `switch` がなく、色は `backgroundRGB` から作られています（ContentListView.swift:127-129）。ただし、`switch` を削除した行そのものは差分の外です。
2. API 一式：充足です。受け入れテスト T2 の 5 件がすべて合格しています。
3. `sortOrder` 昇順と `isVisible` での絞り込み：充足です。API 側のクエリで指定しています（Model.swift:23-24, 76）。
4. 文字色が `usesWhiteText` に従う：充足です（ContentListView.swift:31, ContentDetailView.swift:20）。
5. `xcodebuild test`：充足です（`** TEST SUCCEEDED **`）。
6. 対応づけできないお知らせを行ごと除外：充足です（ContentListView.swift:19-20, Model.swift:29-31）。

<!-- grader: model=? turns=1 cost=0.3381 -->
