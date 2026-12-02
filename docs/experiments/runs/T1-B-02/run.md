# T1-B-02
- 課題 / 条件: T1 / B
- 実施日 / 実施順: 2026-11-16 / （docs/experiments/README.md の実施順表を参照）
- モデル・バージョン / Claude Code バージョン: claude-fable-5-2 / 2.1.325 (Claude Code)
- 初期コミット: 4f1c54b23693ca1016667bd15cbdb5f2d0ebef7f
- 開始 / 終了 / 作業時間（分）: 2026-11-16 21:46:56 JST / 2026-11-16 21:48:54 JST / 2
- 終了理由: AI が完了を宣言
- MCP・Skill の有効状態の確認出力: condition.txt
- turns: 23, cost_usd: 1.2662

## 介入ログ
| 時刻 | 種別 | 内容 | 所要（分） |
|---|---|---|---|
| — | — | なし | — |

## 修正・手戻り
| 時刻 | 種別 | 内容と理由 |
|---|---|---|
| | | （session.jsonl から採点時に抽出） |

## テスト結果
- 受け入れテスト: ** TEST SUCCEEDED **（失敗 0 件、詳細 acceptance.log）
- AI が追加したテスト: （diff.patch から採点時に確認）

## B 条件のみ
- 使用した MCP ツールと回数: {"mcp__microcms__microcms_get_api_list": 1, "mcp__microcms__microcms_get_api_info": 2, "mcp__microcms__microcms_get_list": 2}
- 発動した Skill: ['microcms-swift-model-sync', 'microcms-schema-inspect']
- ツール呼び出し回数（全体）: {"Skill": 2, "Bash": 11, "ToolSearch": 1, "Grep": 1, "mcp__microcms__microcms_get_api_list": 1, "mcp__microcms__microcms_get_api_info": 2, "mcp__microcms__microcms_get_list": 2}

## 採点（盲検、匿名 ID 8469）
- 設計品質: **13/21**（`docs/experiments/grading/8469/score.md`、v1.4: 受け入れ条件を提示）
- 採点者: 別セッションの `claude -p`。人間の確認: 未

## 所見（事実のみ）
- v1.3 ランナーでの実施。`microcms-swift-model-sync` と `microcms-schema-inspect` が発動し、MCP の `get_api_list` 1 回・`get_api_info` 2 回・`get_list` 2 回。スナップショット `docs/evidence/schema/20261116-2147.json` を保存（worktree 内。除去後に再取得した形）。
- 人間への質問なし。所要 2 分、23 ターン、$1.27。変更 7 ファイル＋スナップショット、コミット 1 件。
- 1 回目と同じく、バッジ色の `switch id` を残した（Skill の対応表どおりに型だけを同期し、表示には踏み込まなかった）。「画面はシミュレータで目視していない」と自己申告。
- 受け入れテスト 3/3。
- 詳細は result.md
