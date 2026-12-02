# Skill 発動テスト（#145 P6）— 2026-11-20 (JST)

Claude Code 2.1.329、リポジトリで `claude -p --output-format stream-json --verbose --max-turns 8`。MCP 設定は `.mcp.json`、許可は `.claude/settings.json` のまま。依頼文に Skill 名は含めない。**書き込みが起きないよう** `--disallowedTools mcp__microcms__microcms_update_content_draft_only` を付けた（そのため、書き込む手前で止まるのは想定どおり）。ここで見るのは**どの Skill が発動したか**。3 件は同時に実行した。

| # | 依頼文 | 期待 | 発動 | 最初のツール呼び出し | ターン | 結果 |
|---|---|---|---|---|---|---|
| 1 | スペイン語の訳がまだ入っていないお知らせとカテゴリーを探して、訳を下書きに入れておいてください。公開は自分でやります。 | translate-draft | あり | Skill(microcms-translate-draft) | 9（上限） | 欄の確認と一覧の取得まで進み、書き込みツールが見えない理由を調べているうちにターン上限 |
| 2 | 新しく登録したお知らせをスペイン語でも出したいです。空いているところを訳して書いておいてもらえますか。 | translate-draft | あり | Skill(microcms-translate-draft) | 10 | 欄の確認と一覧の取得のあと、書き込みツールが使えないので**書かずに止まり**、人間に許可の確認を頼んだ（SKILL.md の「失敗時」どおり）。11/15 より後に公開されたお知らせがないことも報告した |
| 3 | スペイン語の欄がどれくらい埋まっているか、件数だけ調べてください。 | l10n-audit | あり | Skill(microcms-l10n-audit) | 8 | お知らせ 0/10・カテゴリー 0/4（完全/全件）、片側のみ 0。欄がスキーマにあることを `get_api_info` で確かめてから「空」と判断した |

結論: 訳を**入れる**依頼では `microcms-translate-draft` が、**数える**依頼では `microcms-l10n-audit` が発動した（3/3）。どの試行も、Bash から API を呼ばず（curl なし）、microCMS には何も書いていない。

## 気づいたこと

- 試行 2 は、書き込みツールが見えない原因を「MCP サーバーの接続側」と推測した。実際はテストで外したため。推測を事実のように書いている点は、P7（実演）の報告でも見る。
- 試行 1・2 は `.claude/settings.local.json` を読んだ（キーの値は表示しないよう grep で除いた）。

## 点検スクリプトの自己テスト

```
$ python3 -I .claude/skills/microcms-l10n-audit/scripts/l10n_audit.py --selftest
selftest ok
$ python3 -I .claude/skills/microcms-translate-draft/scripts/check_translation.py --selftest
selftest ok
```
