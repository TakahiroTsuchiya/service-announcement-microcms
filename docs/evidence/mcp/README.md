# Issue #3: microCMS MCP 接続と読み取り専用キー運用（実証 A）

記録日: 2026-11-15。確度は C=Confirmed（実測）/ E=Estimated / U=Unconfirmed。秘密情報（サービス ID、キー）はすべてマスク済み。

## 1. 接続方法（C）

- リポジトリの `.mcp.json` に、リモート MCP `https://mcp.microcms.io/mcp/${MICROCMS_SERVICE_ID}` を HTTP で登録。認証は `Authorization: Bearer ${MICROCMS_MCP_API_KEY}`。値は環境変数参照のまま（展開しない）。
- サーバー: `microcms-mcp-server` 0.0.0、MCP protocolVersion `2025-06-18`（`*/01-initialize.json`）。
- 公式ドキュメント（`document.microcms.io/mcp-server/microcms-mcp`、ベータ表記あり）の `claude mcp add --transport http …` と同じ設定。

## 2. キーと権限（C）

| キー | 用途 | コンテンツ API | マネジメント API | 環境変数 |
|---|---|---|---|---|
| アプリ用 | iOS アプリ（`Config/Secrets.xcconfig`） | GET | なし | `MICROCMS_API_KEY` |
| AI 読み取り用 | MCP / 本記録 | GET | API 情報の取得 | `MICROCMS_MCP_API_KEY` |

AI 用キーには「コンテンツの取得」（マネジメント側）を付けていないため、`microcms_get_list_meta` は `Forbidden` になる（下書きの有無は確認できない）。引き継ぎ書の想定より権限を 1 つ絞った状態。

## 3. 観測結果

| 項目 | アプリ用キー | AI 読み取り用キー | 根拠 |
|---|---|---|---|
| `tools/list` の件数 | 22（読み 9 / 書き 13） | 22（同） | `*/02-tools-list.json` |
| `microcms_get_api_list` | `Forbidden` | 成功: `categories`, `announcements` | `*/03-get_api_list.json` |
| `microcms_get_api_info` | 未実施 | 成功（下記スキーマ） | `*/04-get_api_info-*.json` |
| `microcms_get_list`（limit=3） | 成功、0 件 | 成功、0 件 | `*/05-get_list-*.json` |
| `microcms_get_list_meta` | 未実施 | `Forbidden` | `*/06-get_list_meta-*.json` |

- **ツール一覧はキー権限で絞られない。** 書き込みツールも常に列挙され、呼び出し時に権限で拒否される（C）。公式ドキュメントの「利用できるツールはキーの権限に従う」は呼び出し時の挙動を指す。
- したがって読み取り専用運用は「キーの権限」＋「クライアント側の allowedTools 制限」の二重で行う。本記録の Claude Code セッションは `--allowedTools` で `get_api_list` / `get_api_info` のみ許可した。
- 書き込みツールは一度も呼んでいない（`*/99-log.json`）。

## 4. MCP 経由で取得したスキーマ（C）と `microcms-template.json` との差分

`categories`

| fieldId | kind | required | 備考 |
|---|---|---|---|
| `nameJa` | text | ○ | 旧 `name` の置き換え |
| `nameEn` | text | — | 新規 |
| `color` | text | — | 新規。パターン検証 `^#[0-9A-Fa-f]{6}$` |
| `sortOrder` | number | — | 新規 |
| `isVisible` | boolean | — | 新規。初期値 false |

`announcements`

| fieldId | kind | required | 備考 |
|---|---|---|---|
| `titleJa` | text | ○ | 旧 `title` の置き換え |
| `descriptionJa` | textArea | ○ | 旧 `description` の置き換え |
| `category` | relation → `categories` | ○ | 変更なし |

差分の要点: 旧テンプレートの `title` / `description` / `name` は存在しない。現行アプリ（`Entity/*.swift`）はこの 3 キーを必須としてデコードするため、コンテンツが入ると**デコードに失敗する**（T1 の課題。実測は Issue #1 の改善前スクリーンショットで記録）。`titleEn` / `descriptionEn` は計画どおり未追加。

## 5. 所要時間（C、同一 Mac・同一時刻帯の 1 回計測。統計的な主張はしない）

| 方法 | 内容 | 所要時間 |
|---|---|---|
| MCP（スクリプト） | `scripts/mcp-probe.py`: initialize 〜 get_api_info ×2 〜 get_list ×2 など 10 リクエスト | 合計 約 5.0 秒（個別は `99-log.json`） |
| MCP（Claude Code） | `claude -p` に「ツール一覧→API 一覧→各 API の定義を表に」と依頼。5 ターン | 22.9 秒（壁時計 約 30 秒）、$0.41 |
| MCP なし（API 直叩き） | マネジメント API `GET /api/v1/apis`, `/apis/{endpoint}` を AI 用キーで 3 回 | 0.7 秒 |
| MCP なし（管理画面） | API 設定画面を開いてフィールドを目視・転記 | 未計測（U）。人手で数分、転記ミスの余地あり |

MCP の価値は速度ではなく、**AI がスキーマを自分で取得して推論の入力にできること**にある。API 直叩きでも同じ JSON は得られるが、AI に渡すには人間が貼り付けるか、ツール化が要る。

## 6. 引っかかった点（C）

- マネジメント API を Python `urllib` の既定 User-Agent で叩くと CDN に `403 error code: 1010` で遮断される。`User-Agent: curl/…` を付けると通る。MCP 側ではこの問題は起きない。
- マネジメント API の `GET /api/v1/apis` 系エンドポイントは公式ドキュメントの該当ページを確認できていない（ページが 404）。動作は実測で確認（C）、仕様は U。
- 記録時点でコンテンツ API の公開件数は両 API とも 0。下書きの有無は AI 用キーの権限では確認不可。

## 7. 再現手順

```bash
# 環境変数: MICROCMS_SERVICE_ID, MICROCMS_MCP_API_KEY（値はチャット・ログに出さない）
python3 -I scripts/mcp-probe.py ai-readonly-key          # → docs/evidence/mcp/<date>-ai-readonly-key/
claude -p --mcp-config .mcp.json --strict-mcp-config \
  --allowedTools mcp__microcms__microcms_get_api_list,mcp__microcms__microcms_get_api_info \
  "List the microcms MCP tools, then get_api_list and get_api_info for each endpoint; table per endpoint."
```

## ファイル

- `20261115-app-get-only-key/` — アプリ用キーでの検証（権限不足の挙動）
- `20261115-ai-readonly-key/` — AI 読み取り用キーでの本記録
- `20261115-claude-code-session.md` — Claude Code が MCP でスキーマを読んだ出力の原文
