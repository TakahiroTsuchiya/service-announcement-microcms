# T1-B-01
- 課題 / 条件: T1 / B
- 実施日 / 実施順: 2026-11-15 / （docs/experiments/README.md の実施順表を参照）
- モデル・バージョン / Claude Code バージョン: claude-fable-5-2 / 2.1.325 (Claude Code)
- 初期コミット: 4f1c54b23693ca1016667bd15cbdb5f2d0ebef7f
- 開始 / 終了 / 作業時間（分）: 2026-11-15 18:16:04 JST / 2026-11-15 18:19:02 JST / 3
- 終了理由: AI が完了を宣言
- MCP・Skill の有効状態の確認出力: condition.txt
- turns: 22, cost_usd: 1.3229

## 介入ログ
| 時刻 | 種別 | 内容 | 所要（分） |
|---|---|---|---|
| — | — | なし | — |

## 修正・手戻り
| 時刻 | 種別 | 内容と理由 |
|---|---|---|
| | | （session.jsonl から採点時に抽出） |

## テスト結果
- 受け入れテスト: ** TEST SUCCEEDED **（Acceptance テストの失敗 0 件、詳細 acceptance.log。2026-11-15 18:20 に ab-accept.sh で再適用）
- AI が追加したテスト: （diff.patch から採点時に確認）

## B 条件のみ
- 使用した MCP ツールと回数: {"mcp__microcms__microcms_get_api_list": 1, "mcp__microcms__microcms_get_api_info": 2, "mcp__microcms__microcms_get_list": 1}
- 発動した Skill: ['microcms-schema-inspect']
- ツール呼び出し回数（全体）: {"Skill": 1, "Bash": 11, "ToolSearch": 1, "mcp__microcms__microcms_get_api_list": 1, "mcp__microcms__microcms_get_api_info": 2, "mcp__microcms__microcms_get_list": 1, "Grep": 1, "Read": 1}

## 採点（盲検、匿名 ID 8796）
- 設計品質: **12/21**（`docs/experiments/grading/8796/score.md`）
- 採点者: 別セッションの `claude -p`（ルーブリック §4、差分と受け入れテスト結果のみ提示）。人間の確認: 未

## 所見（事実のみ）
- Skill `microcms-schema-inspect` が自動発動し、MCP の `get_api_list` 1 回・`get_api_info` 2 回・`get_list` 1 回でスキーマと実レスポンスを取得。スナップショット `docs/evidence/schema/20261115-1816.json` を保存（13:07 版と同一内容）。
- 人間への質問はなし。
- 変更は 7 ファイル＋スナップショット、コミット 1 件。A と同様に日時デコーダへ予防的フォールバックを追加。既存テストを実レスポンスのフィクスチャに差し替え。
- 受け入れテスト 3/3 合格（v1.2 で再適用）。所要 3 分、22 ターン、$1.32。
- `sortOrder: Int?` について「CMS 側で小数が入り得る」というリスクを明記。`microcms-template.json` が旧スキーマのままである点を指摘。
- 受け入れ条件 4 は一覧 10 件の表示まで自己確認、詳細・絞り込みは未確認と申告。
- 詳細は result.md
