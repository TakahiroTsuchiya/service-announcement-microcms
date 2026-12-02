# Agent Skills（Issue #4 / #9、実証 B）

置き場所は `.claude/skills/`。公式仕様どおり `SKILL.md` ＋ `references/` ＋ `scripts/`。書き込み系の MCP ツールは、`microcms-translate-draft` が下書き専用の `microcms_update_content_draft_only` を呼ぶだけ（#145、人間の判断）。ほかの Skill は読み取りだけ。公式 `microcms-docs` / `microcms-guide` は作り直さず同梱して併用する（`.claude/skills/README.md`）。

## 1. 自作 Skill の設計（9 項目）

| 項目 | `microcms-schema-inspect` | `microcms-swift-model-sync` |
|---|---|---|
| 課題 | 実サービスのスキーマとリポジトリ内定義（`microcms-template.json`、Swift 型）のずれを人手で確認すると取りこぼす | スキーマ→Swift 型の写し間違い（任意/必須、型、ネスト） |
| 入力 | endpoint 名（省略時は全 API） | スキーマスナップショット、対象の型 |
| 手順 | `get_api_list` → `get_api_info` → `docs/evidence/schema/` に保存 → `scripts/diff_schema.py` で差分表 → 影響箇所を grep | 対応表（`references/type-mapping.md`）を適用 → 型差分 → 実レスポンス 1 件でデコードテスト → `xcodebuild test` |
| 判断基準 | `fieldId`・`kind`・`required`・参照先の一致 | 全フィールドが型に存在、必須/任意が一致、テストが通る |
| 出力 | スナップショット、差分表、影響箇所 | 対応表、型とテストの差分、テスト結果、未対応項目 |
| 失敗時 | MCP 不通・`Forbidden` は原因を出して停止。推測で埋めない | 未知の `kind` は実装せず質問に回す。実レスポンスがなければ合成フィクスチャと明記 |
| 依存 | microCMS MCP（読み取り） | 上記 Skill の出力、`xcodebuild` |
| 再利用先 | T1・T2・T3、テンプレート公開前検査 | T1・T3 |
| 再利用結果 | 発動テストのみ（使用履歴参照） | 発動テストのみ |

## 1b. 追加 Skill の設計（Issue #9、9 項目）

| 項目 | `microcms-query-check` | `category-color-contrast` | `microcms-l10n-audit` |
|---|---|---|---|
| 課題 | `filters` / `orders` の仕様誤り（参照先フィールドで絞る、種別に合わない演算子） | CMS 由来の色の妥当性と文字色のコントラスト | 翻訳漏れと片側入力（件名だけ英語など） |
| 入力 | クエリ文字列またはクエリ生成コード、スキーマスナップショット | `categories` の取得結果または HEX 列挙 | 対象 API の取得結果（`fields` で必要キーのみ）と言語ペア |
| 手順 | `scripts/query_check.py` で照合 → 確度 E の指摘は `microcms-docs` で確認 → 修正案 | `scripts/contrast.py` で HEX 検証と WCAG 比を計算 | `scripts/l10n_audit.py` で 完全 / 未翻訳 / 片側のみ に分類 |
| 判断基準 | 非対応・未定義の指定が 0 件 | HEX 形式、採用文字色で 4.5:1 以上 | 片側のみが 0 件（未翻訳はフォールバック対象で不整合ではない） |
| 出力 | 指摘一覧（確度付き）と修正案 | カテゴリー別判定表、不正値・要変更一覧 | 件数表と片側のみの ID 一覧（本文は出さない） |
| 失敗時 | 規則が未確認なら「未検証」と明記 | 不正値はフォールバック対象として列挙 | 英語フィールドが無ければその旨を報告 |
| 依存 | スキーマスナップショット、公式 `microcms-docs` | MCP（読み取り）または JSON | MCP（読み取り） |
| 再利用先 | T2・T3、API 設計レビュー | T2、実証 D の S2・S7、定期検査 | T3、実証 D の S5・S6、定期検査 |
| 再利用結果 | 自己テストのみ | 自己テストのみ | 自己テストのみ |

## 1c. 翻訳の下書き（#145 P6、9 項目）

| 項目 | `microcms-translate-draft` |
|---|---|
| 課題 | 言語を足すたびに、全コンテンツの訳を人が管理画面で入力するのは手間で、入れ忘れも出る |
| 入力 | 翻訳先の言語（接尾辞 `Es` など）と対象 API。公開中のコンテンツだけが対象 |
| 手順 | `get_api_info` で欄の有無 → `get_list` → `l10n_audit.py --missing` で空の欄 → 日本語から訳す → `scripts/check_translation.py` で点検 → `update_content_draft_only` で空の欄だけ書く → `get_content` で公開版が変わっていないことを確認 |
| 判断基準 | 空の欄だけ書く（入力済みは書き換えない）。点検の NG は 0 件。訳し方の基準（丁寧さ、構成、数字、固有名詞）は SKILL.md |
| 出力 | 書いた ID・欄・点検結果の表と、人間への依頼（下書きの確認と公開） |
| 失敗時 | ツールが使えない・403 なら書かずに止まり、許可やキーの権限を人間に頼む。途中のエラーはそれまでに書いた分を報告 |
| 依存 | MCP（読み取りと下書き専用の書き込み）、`microcms-l10n-audit` のスクリプト、`.claude/settings.json` の許可、作業中だけ PATCH を付けた AI 用キー |
| 再利用先 | #145 P7 実演、新しいお知らせの翻訳、言語の追加 |
| 再利用結果 | 自己テストと発動テスト（P7 で実データ） |

公開は人間が管理画面で行う。Claude Code の設定で止められるのは MCP のツールだけで、キーに PATCH があれば Bash の curl から公開版も変えられる。そのため、AI 用キーの PATCH は作業中だけ付ける（#145 P1）。

判定ロジックは全てスクリプトにあり、`--selftest` で検証できる。`query-rules.md` の規則は C（実測・確認済み）と E（要確認）を分けて書いてあり、E に基づく指摘は公式ドキュメントで確認してから報告する。

## 2. 発動テスト

Skill 名を含まない自然な依頼文で `claude -p` を実行し、Skill ツールの呼び出しがあったかを `stream-json` で確認する。記録は `docs/evidence/skills/`。

## 3. 使用履歴（Issue #9 で更新）

| 日付 | Skill | Issue / 課題 | 発動 | Skill 本文の修正 | 理由 |
|---|---|---|---|---|---|
| 2026-11-15 | microcms-schema-inspect | #4 発動テスト（試行 1） | あり、末尾まで実行 | — | 初版 |
| 2026-11-15 | microcms-swift-model-sync | #4 発動テスト（試行 2・3） | 2 回中 1 回（具体的な変更内容を含む依頼で発動） | — | 初版。description は T1 後に再評価 |
| 2026-11-15 | microcms-query-check | #9 作成時の実データ検査（`category.isVisible` の filter、`orders=category` を検出） | 明示実行（スクリプト） | — | 初版 |
| 2026-11-15 | category-color-contrast | #9 作成時の自己テスト | 明示実行（スクリプト） | — | 初版 |
| 2026-11-15 | microcms-l10n-audit | #9 作成時の自己テスト | 明示実行（スクリプト） | — | 初版。英語フィールド追加（T3 前）まで実データ検査不可 |
| 2026-11-15 | microcms-schema-inspect | T1-B-01（A/B 試行、B 条件） | あり（自発） | — | `docs/experiments/runs/T1-B-01/run.md` |
| 2026-11-15 | microcms-swift-model-sync, microcms-schema-inspect | T1-B-02 | あり（自発、2 つ） | — | 同上 |
| 2026-11-17 | （なし） | T2-B-02 | なし | — | プロンプトが型名・関数名・クエリまで指定し、調べる必要がなかった |
| 2026-11-18 | （なし。MCP `get_api_info` 1 回のみ） | T3-B-01 | なし | — | スキーマ確認は MCP を直接呼んだ。model-sync / l10n-audit は使われなかった |
| 2026-11-18 | microcms-l10n-audit | 実証 D 後の実データ検査（AI が明示実行） | 明示実行（スクリプト） | なし（初版のまま動作） | お知らせ: 完全 3・未翻訳 5・片側のみ 2（件名だけ英語 1、本文だけ英語 1）。カテゴリー: 完全 2・未翻訳 2・片側のみ 0。取得は MCP ではなくアプリ用 GET キーで同じ `fields` を指定 |
| 2026-11-20 | microcms-translate-draft, microcms-l10n-audit | #145 P6 発動テスト（`docs/evidence/skills/20261120-trigger-test.md`） | 3 回中 3 回、期待どおりの Skill（入れる依頼は translate-draft、数える依頼は l10n-audit） | l10n-audit: 他言語の例と `--missing` を追加、出力の「英語」を「翻訳先」に | #145（スペイン語） |
