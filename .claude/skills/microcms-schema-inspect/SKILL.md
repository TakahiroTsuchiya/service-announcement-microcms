---
name: microcms-schema-inspect
description: microCMS の実サービスのスキーマ（API 一覧とフィールド定義）を MCP で取得してスナップショットを保存し、リポジトリ内の定義（`schemas/` のスキーマ JSON、Swift の Codable 型）とのずれを表にする。「スキーマを確認して」「フィールドが変わっていないか」「schemas と実サービスの差分」「モデルを直す前に実際の定義を見て」といった依頼のとき、および microCMS のフィールド名・型・必須に依存するコード（Entity、クエリ、表示）を変更する前に使う。読み取り専用で、microCMS には何も書き込まない。
---

# microcms-schema-inspect

実サービスの定義を「取得 → 保存 → 差分」の順で確定させる。推測でフィールドを埋めない。

## 前提

- microCMS MCP の `mcp__microcms__microcms_get_api_list` と `mcp__microcms__microcms_get_api_info` が使えること。
- 使えない場合は**ここで止めて報告**する（MCP 未接続、キー権限不足 = `Forbidden`）。代替は `python3 -I scripts/mcp-probe.py <label>`（環境変数 `MICROCMS_SERVICE_ID` / `MICROCMS_MCP_API_KEY` が必要。値は出力しない）。

## 手順

1. `microcms_get_api_list` を呼ぶ。対象 endpoint が指定されていればそれだけ、なければ全件。
2. endpoint ごとに `microcms_get_api_info` を呼ぶ。
3. スナップショットを `docs/evidence/schema/<YYYYMMDD>-<HHMM>.json` に保存する。形式:
   ```json
   {"fetchedAt": "<ISO8601>", "source": "microcms MCP get_api_info",
    "apis": {"<endpoint>": {"type": "list|object", "apiFields": [ ...get_api_info の apiFields をそのまま... ], "customFields": [ ... ]}}}
   ```
   サービス ID・API キー・コンテンツ本文は含めない。
4. 差分を出す:
   ```bash
   python3 -I .claude/skills/microcms-schema-inspect/scripts/diff_schema.py docs/evidence/schema/<file>.json schemas
   ```
   出力は Markdown 表（endpoint / fieldId / 状態 / リポジトリ側 / 実サービス側）。
5. 変更されたフィールド ID を `ios/ServiceAnnouncement/` 内で `grep` し、影響を受ける Swift の型・クエリ・表示箇所を列挙する。
6. 報告する。

## 判断基準

一致とみなすのは、`fieldId`・`kind`・`required`・参照先 endpoint がすべて同じとき。`name`（表示名）や説明文の違いは差分に数えない。バリデーション（パターン、文字数）は参考情報として表の備考に載せる。

## 出力

- スナップショットのパス
- 差分表（差分がなければ「差分なし」と、比較したフィールド数）
- 影響箇所の一覧（ファイル:行）
- Confirmed（取得値）と Inferred（影響の推定）を分けて書く

## 失敗時

- `Forbidden`: キーに「API 情報の取得」権限がない。権限の追加は人間が行う。推測で続けない。
- endpoint が見つからない: `get_api_list` の結果をそのまま示し、指定名の誤りかを人間に確認する。
- 書き込み系ツール（create / update / delete / patch / upload）はこの Skill からは呼ばない。

## 再利用先

T1（スキーマ→Swift モデル）、T2（色・表示順・非表示のフィールド確認）、T3（英語フィールド追加後の再確認）、公開テンプレートのリリース前検査。
