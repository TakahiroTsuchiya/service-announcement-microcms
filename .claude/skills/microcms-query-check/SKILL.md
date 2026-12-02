---
name: microcms-query-check
description: microCMS コンテンツ API のクエリ（`filters`、`orders`、`fields`、`limit`、`offset`、`depth`）が、対象 API のフィールド種別に対して使える指定かをスキーマスナップショットと照合して検査する。「このクエリで絞り込める？」「参照先のフィールドで filter したい」「orders に使えるか」「filters の書き方を確認」「クエリ生成コードをレビューして」といった依頼、`URLComponents` でクエリを組み立てるコードを書く・変更するときに使う。仕様の根拠は公式 Skill `microcms-docs` で確認する。
---

# microcms-query-check

仕様の思い込みで動かないクエリを書かないための検査。判定はスクリプト、根拠は公式ドキュメント。

## 入力

- 検査したいクエリ文字列（例: `filters=isVisible[equals]true[and]category[equals]abc&orders=sortOrder&limit=100`）、またはクエリを組み立てる Swift コードの該当箇所。
- 対象 API の最新スキーマスナップショット（`docs/evidence/schema/*.json`。なければ `microcms-schema-inspect` を先に実行）。

## 手順

1. コードからクエリを検査する場合は、生成される文字列を書き出す（分岐があれば分岐ごとに）。
2. 検査を実行する。
   ```bash
   python3 -I .claude/skills/microcms-query-check/scripts/query_check.py <snapshot.json> <endpoint> '<query string>'
   ```
3. 出力の指摘ごとに、`references/query-rules.md` の確度を見る。**確度 E（推定）の規則に基づく指摘は、`microcms-docs` で該当ページ（コンテンツ API の GET /api/v1/{endpoint} のクエリパラメータ）を確認してから「違反」と報告する**。確認できなければ「未検証」と書く。
4. 修正案を添える（例: 参照先フィールドでの絞り込み → 参照先の ID を列挙して `category[equals]a[or]category[equals]b`、または取得後にアプリ側で絞る）。

## 判断基準

- 存在しないフィールド名、フィールド種別に使えない演算子、参照先フィールド（`category.xxx`）での `filters`、`limit` > 100、`orders` に使えない種別、の指摘が 0 件であること。

## 出力

- 指摘一覧（位置 / 内容 / 確度 C・E / 修正案 / 根拠 URL または「未検証」）。
- 指摘がなければ「検査項目 N 件、指摘なし」と、照合に使ったスナップショットのファイル名。

## 失敗時

- スナップショットがない → 作ってから。
- `references/query-rules.md` と公式ドキュメントが食い違う → 公式を優先し、`query-rules.md` を直してからその差分も報告する。

## 再利用先

T2（`orders=sortOrder`、`filters=isVisible[equals]true`）、T3（`fields` での取得量削減）、API 設計レビュー。
