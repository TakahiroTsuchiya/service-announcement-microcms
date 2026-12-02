# Claude Code セッションが MCP でスキーマを読んだ記録 — 2026-11-15 11:29 JST

- 実行: `claude -p --mcp-config .mcp.json --strict-mcp-config --allowedTools mcp__microcms__microcms_get_api_list,mcp__microcms__microcms_get_api_info "<prompt>"`
- Claude Code 2.1.325、キー: AI 読み取り用（コンテンツ API GET、マネジメント API「API 情報の取得」）
- 結果: is_error=False, turns=5, duration_ms=22853, cost_usd=0.4092
- 壁時計: 約 30 秒（プロセス起動含む）

## プロンプト

> You have a microCMS MCP server connected. 1) List the names of all tools the microcms MCP server exposes (just names). 2) Call microcms_get_api_list, then microcms_get_api_info for every endpoint it returns. 3) Output a Markdown table per endpoint with columns fieldId / kind / required. Do not call any tool whose name contains create, update, delete, patch or upload. Keep the answer under 300 words.

## モデルの出力（原文のまま）

読み取り専用で完了しました。呼んだのは `get_api_list` 1回と `get_api_info` 2回のみで、書き込み系ツールは呼んでいません。

## 1) microcms MCP のツール名(22個)

- **読み取り系(10)**: `microcms_get_api_list`, `microcms_get_api_info`, `microcms_get_list`, `microcms_get_list_meta`, `microcms_get_content`, `microcms_get_content_meta`, `microcms_get_media`, `microcms_get_member`, `microcms_get_members`
- **書き込み系(未使用、12)**: `microcms_create_api`, `microcms_create_content_draft`, `microcms_create_content_published`, `microcms_create_contents_bulk_draft`, `microcms_create_contents_bulk_published`, `microcms_update_content`, `microcms_update_content_draft_only`, `microcms_update_content_reservation`, `microcms_patch_content_created_by`, `microcms_patch_content_status`, `microcms_delete_content`, `microcms_delete_media`, `microcms_upload_media`

訂正: 読み取り系は9個、書き込み系は13個です(合計22個)。

## 2) API 一覧

`get_api_list` が返したのは `categories` と `announcements` の2件で、どちらもリスト形式です。カスタムフィールドはどちらにもありません。

## 3) フィールド定義

### `categories`

| fieldId | kind | required |
|---|---|---|
| nameJa | text | true |
| nameEn | text | false |
| color | text | false |
| sortOrder | number | false |
| isVisible | boolean | false |

`color` には `^#[0-9A-Fa-f]{6}$` のパターン検証があり、`isVisible` の初期値は `false` です。

### `announcements`

| fieldId | kind | required |
|---|---|---|
| titleJa | text | true |
| descriptionJa | textArea | true |
| category | relation | true |

`category` の参照先は `categories` です。
