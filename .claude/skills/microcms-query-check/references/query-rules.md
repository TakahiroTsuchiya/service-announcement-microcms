# microCMS コンテンツ API クエリ規則（検査用）

確度: **C** = 本プロジェクトで実測または公式ドキュメントで確認済み / **E** = 一般に知られている仕様だが、このプロジェクトではまだ公式ページで再確認していない。E の規則で指摘する前に `microcms-docs` で確認し、確認できたら C に更新する。

## 共通（C: 2026-11-15 実測、`docs/evidence/microcms/20261115-sample-data-observations.md`）

- `limit` の既定は 10。上限 100（E）。`offset` で続きを取得。
- 任意フィールドは未入力だとレスポンスから**キーごと省略**される。
- `fields=id,titleJa,category.id,category.nameJa` のように、参照先のフィールドも `.` で選べる。
- 参照先フィールドでの `filters`（例: `category.isVisible[equals]true`）は**エラーにならず 0 件**を返す（C: 全カテゴリーが true の状態でも 0 件だった。2026-11-15 再観測）。参照先で絞りたいときは参照先の ID を `[or]` で列挙するか、取得後にアプリ側で絞る。
- `filters=category[equals]<コンテンツID>` は動作する。

## `filters` の演算子とフィールド種別（E。公式: コンテンツ API「GET /api/v1/{endpoint}」の filters の節）

| 種別 | 使える演算子（E） | 備考 |
|---|---|---|
| text / textArea / richEditor | equals, not_equals, contains, not_contains, exists, not_exists, begins_with | |
| number | equals, not_equals, less_than, greater_than, exists, not_exists | |
| boolean | equals, not_equals, exists, not_exists | `isVisible[equals]true` は実測 C |
| date | equals, not_equals, less_than, greater_than, exists, not_exists | 日付文字列で比較 |
| select | contains, not_contains, exists, not_exists | `equals` は不可（引き継ぎ書の記載。要確認） |
| relation | equals, not_equals, exists, not_exists | 値は参照先のコンテンツ ID |
| relationList | contains, not_contains, exists, not_exists | |
| media / file / iframe / custom / repeater | exists, not_exists | |
| システム（createdAt 等） | equals, less_than, greater_than, exists, not_exists | |

結合: `[and]` / `[or]`。両方を混在させるときは優先順位に注意（E）。

## `orders`（E）

- 使える種別: number, date, boolean, text（文字列順）、システム日時（`publishedAt`, `createdAt`, `updatedAt`, `revisedAt`）。
- 降順は `-` を前置（`orders=-sortOrder`）。複数はカンマ区切り。
- relation / select / media 等では並び替えできない。
- 値が未入力のコンテンツの位置は不定（C: sortOrder 全件未入力時に昇順・降順で並びが一致しなかった）。

## `depth`（E）

参照先の展開深さ。既定 1、最大 3。
