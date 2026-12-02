---
name: microcms-l10n-audit
description: microCMS のコンテンツで翻訳先の欄（英語 `titleEn` / `descriptionEn` / `nameEn`、スペイン語 `titleEs` / `descriptionEs` / `nameEs` など）の翻訳漏れと、件名だけ訳がある・本文だけ訳があるといった片側入力を集計する。「翻訳漏れを調べて」「英語が入っていないお知らせは？」「スペイン語の入力状況」「多言語の整合性を確認」といった、調べる・数える依頼、多言語表示の実装前後の検査、運用時の定期検査に使う。読み取り専用で、集計はコンテンツ ID 単位（本文は出力しない）。訳を入れる依頼は `microcms-translate-draft` を使う。
---

# microcms-l10n-audit

D-03（1 コンテンツに ja / en 併記、英語が空なら日本語にフォールバック）の整合条件を機械的に検査する。

## 入力

- 対象 API と言語ペアの定義。既定は英語:
  - `announcements`: `titleJa`→`titleEn`、`descriptionJa`→`descriptionEn`
  - `categories`: `nameJa`→`nameEn`
- ほかの言語は接尾辞を変える。スペイン語（#145）なら `titleJa:titleEs descriptionJa:descriptionEs`、`nameJa:nameEs`。スクリプトは欄の名前を引数で受け取るので、言語を足してもコードは変えない。
- 取得は `mcp__microcms__microcms_get_list` で `fields` を使い**必要なキーだけ**取る（例: `fields: "id,titleJa,titleEn,descriptionJa,descriptionEn"`、`limit: 100`。100 件を超えるときは `offset` で続きを取る）。

## 手順

1. 取得結果を一時ファイルに保存する。
2. 実行する。
   ```bash
   python3 -I .claude/skills/microcms-l10n-audit/scripts/l10n_audit.py <list.json> titleJa:titleEn descriptionJa:descriptionEn
   python3 -I .claude/skills/microcms-l10n-audit/scripts/l10n_audit.py <categories.json> nameJa:nameEn
   # スペイン語
   python3 -I .claude/skills/microcms-l10n-audit/scripts/l10n_audit.py <list.json> titleJa:titleEs descriptionJa:descriptionEs
   ```
   `--missing` を先頭に付けると、未翻訳のコンテンツも ID と空の欄を一覧にする（`microcms-translate-draft` が使う）。
3. 出力の集計と ID 一覧を報告する。

## 判断基準

- **完全**: 全ペアで訳が非空。
- **未翻訳**: 全ペアで訳が空または未設定（フォールバックで表示される。スペイン語は英語、英語も空なら日本語。これは不整合ではない）。
- **片側のみ**: 一部のペアだけ訳がある（件名はスペイン語・本文は英語など、画面で言語が混ざる）。D-03 では**要対応**。
- 翻訳先の欄がスキーマにまだ無い場合は、その旨を報告して終了する。microCMS は空の欄をレスポンスに含めないので、全件が未翻訳でも同じメッセージになる。`get_api_info` で欄の有無を確かめてから判断する。

## 出力

- 件数表（完全 / 未翻訳 / 片側のみ）と、片側のみのコンテンツ ID 一覧（どのフィールドが欠けているか付き）。
- 本文・件名の文字列は出さない。

## 失敗時

- 取得不可 → 原因を報告。件数が多い → ページングして集計のみ報告。
- 書き込みは行わない。訳を下書きに入れるのは `microcms-translate-draft`、公開は人間が管理画面で行う。

## 再利用先

T3（多言語対応）、実証 D の S5・S6（翻訳の追加・フォールバック）、#145（スペイン語）、運用時の定期検査。
