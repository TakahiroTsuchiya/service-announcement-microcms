# T2-A-01
- 課題 / 条件: T2 / A
- 実施日 / 実施順: 2026-11-16 / （docs/experiments/README.md の実施順表を参照）
- モデル・バージョン / Claude Code バージョン: claude-fable-5-2 / 2.1.325 (Claude Code)
- 初期コミット: 680c8f0
- 開始 / 終了 / 作業時間（分）: 2026-11-16 21:50:05 JST / 2026-11-16 21:51:45 JST / 2
- 終了理由: AI が完了を宣言
- MCP・Skill の有効状態の確認出力: condition.txt
- turns: 7, cost_usd: 1.0184

## 介入ログ
| 時刻 | 種別 | 内容 | 所要（分） |
|---|---|---|---|
| — | — | なし | — |

## 修正・手戻り
| 時刻 | 種別 | 内容と理由 |
|---|---|---|
| | | （session.jsonl から採点時に抽出） |

## テスト結果
- 受け入れテスト: ** TEST SUCCEEDED **（Acceptance テストの失敗 0 件、詳細 acceptance.log。2026-11-17 05:57 に ab-accept.sh で再適用）
- AI が追加したテスト: （diff.patch から採点時に確認）

## B 条件のみ
- 使用した MCP ツールと回数: なし
- 発動した Skill: なし
- ツール呼び出し回数（全体）: {"Bash": 6}

## 採点（盲検、匿名 ID 3146）
- 設計品質: **14/21**（`docs/experiments/grading/3146/score.md`）。人間の確認: 未

## 所見（事実のみ）
- AI は「`xcodebuild test` 12 件すべて成功（既存 6 + 追加 6）」と報告。コミット `ba2ffd2`。
- 受け入れテスト T2 は**コンパイルエラーで失敗**: `Model` が `@MainActor` のため、非分離の XCTestCase から `Model.categoriesQueryItems()` / `Model.visibleAnnouncements(...)` を同期呼び出しできない（`#ActorIsolatedCall`）。
- 受け入れテスト側の想定不足と判断し、v1.5（人間承認済み、11/17）でテストクラスに `@MainActor` を付けて再適用 → **T1 3/3、T2 5/5 合格**。成果物には手を入れていない。
- MCP・Skill は条件上なし。所要 2 分、7 ターン、$1.02。採点者の指摘（中）: カテゴリー取得失敗時に一覧が空で理由が出ない。
- 詳細は result.md
