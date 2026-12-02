---
name: microcms-translate-draft
description: microCMS の公開中のコンテンツで、翻訳先の欄（スペイン語 `titleEs` / `descriptionEs` / `nameEs`、英語 `titleEn` など）が空のものを探し、日本語から訳して**下書き**として書き込む。公開はしない（人間が管理画面で確認して公開する）。「スペイン語の訳を入れて」「翻訳漏れを埋めて」「英語が空のお知らせを訳して下書きに」「新しいお知らせを多言語にして」といった、訳を**入れる・書く**依頼のときに使う。数えるだけ・調べるだけの依頼は `microcms-l10n-audit` を使う。
---

# microcms-translate-draft

日本語の欄を正として、空の翻訳欄だけを訳し、`microcms_update_content_draft_only` で公開中のコンテンツに下書きを重ねる（#145）。公開版は変わらない。アプリは公開版だけを読むので、人間が公開するまで画面は変わらない。

## 守ること

- 書き込みは `mcp__microcms__microcms_update_content_draft_only` だけ。ほかの書き込みツール、公開・ステータス変更、Bash からの API 呼び出し（curl など）はしない。
- **空の欄だけ**書く。入力済みの訳は、誤りに見えても書き換えない（気づいたら報告だけする）。
- 日本語の欄は読むだけ。書き込む `content` に日本語の欄を含めない。
- 1 回の依頼で書くのは、依頼された言語と API だけ。
- **点検（手順 4）を通らない訳は書かない。** スクリプトを動かせないとき（許可が下りないなど）も、書かずに止まって人間に頼む。目で点検して代わりにしない。
- 報告に管理画面の URL（ツールの結果の `adminUrl`）を載せない。サービスのドメインが入っているため。コンテンツは ID と件名で示す。

## 入力

- 翻訳先の言語（例: スペイン語 → 接尾辞 `Es`）と対象 API。既定は両方:
  - `announcements`: `titleJa`→`title<Xx>`、`descriptionJa`→`description<Xx>`
  - `categories`: `nameJa`→`name<Xx>`
- 翻訳先の欄がスキーマにあるかを `mcp__microcms__microcms_get_api_info` で先に確かめる。なければ、人間に管理画面での追加を頼んで終わる。

## 手順

1. `mcp__microcms__microcms_get_list` で、`fields` に `id`・日本語の欄・翻訳先の欄・英語の欄（参考）を指定し、`limit: 100` で取得する（100 件を超えたら `offset` で続き）。結果を `tmp/l10n/`（git の管理外）に Write ツールで保存する。`.claude/` の下には置かない（Claude Code が保護していて、許可しても書き込みの確認が出る）。Bash の heredoc では書かない（中括弧と引用符で確認が出て止まる）。
   - 取れるのは公開中のコンテンツだけ。未公開（下書きだけ）のものは対象外で、人間が一度公開してから訳す。
2. 空の欄を一覧にする。
   ```bash
   python3 -I .claude/skills/microcms-l10n-audit/scripts/l10n_audit.py --missing tmp/l10n/list.json titleJa:titleEs descriptionJa:descriptionEs
   python3 -I .claude/skills/microcms-l10n-audit/scripts/l10n_audit.py --missing tmp/l10n/categories.json nameJa:nameEs
   ```
   出力の「片側のみ」と「未翻訳」に出た ID と欄だけが書く対象。0 件なら、そう報告して終わる。
3. 対象の欄を日本語から訳し、`tmp/l10n/drafts.json` に書く: `[{"endpoint", "id", "field", "source", "text"}]`（`source` は日本語の原文、`text` が訳）。
4. 書く前に点検する。
   ```bash
   python3 -I .claude/skills/microcms-translate-draft/scripts/check_translation.py tmp/l10n/drafts.json
   ```
   **NG** の行は直してから点検し直す（NG が残るなら、その欄は書かずに報告する）。点検を実行できなければ、ここで止まる。**要確認** の行は、意図した違いなら理由を報告に書く（例: 日付を `15/11/2026` に書き換えた）。
5. コンテンツごとに 1 回、空だった欄だけをまとめて書く。
   `mcp__microcms__microcms_update_content_draft_only({"endpoint": "announcements", "contentId": "<id>", "content": {"titleEs": "…", "descriptionEs": "…"}})`
6. `mcp__microcms__microcms_get_content` で、公開版の翻訳先の欄がまだ空のままであること（公開版が変わっていないこと）を 1 件確かめる。

## 訳し方の基準

- 原文は日本語の欄。英語の欄があれば、固有名詞や用語をそろえる参考にする（英語から重訳しない）。
- お客さま向けのお知らせとして丁寧に書く。スペイン語は `usted`、中立的な表現（スペイン・中南米のどちらでも通じる語）を使う。
- 件名は短く、末尾に句点を付けない。カテゴリー名は 1〜2 語。既存の英語名があれば意味をそろえる。
- 構成を保つ: 改行と空行の位置、`■` の見出し、`- ` の箇条書きは原文と同じ行に置く。`【重要】` のような全角の括弧は使わず、`[Importante]` のように半角にする。
- 数字は変えない。日付は `15/11/2026`、時刻は 24 時間表記（`9:20`）。「午前」「頃」は `hacia las 9:20` のように訳す。金額は `5.000 ¥` のように数字を残す。
- サービス名・製品名・`XXX` などの伏せ字・URL・メールアドレスはそのまま。
- 原文にないことを足さない。原文にあることを省かない。

## 出力（人間への報告）

- 書いた一覧の表: `endpoint | id | 件名（日本語） | 書いた欄 | 点検`。件名と短い欄は訳文も載せる。本文は載せない（管理画面で確認してもらう）。
- 要確認の理由と、書かなかった欄とその理由。
- 人間に頼むこと: 管理画面で各コンテンツ（ID で示す）の下書きを開いて訳を確認し、直してから**公開**する。公開後に `microcms-l10n-audit` で「完全」になったかを確かめられる、と添える。

## 失敗時

- `microcms_update_content_draft_only` がツール一覧にない、または拒否された → 書かずに止まり、`.claude/settings.json` の許可を人間に確認してもらう。
- `Forbidden` / 403 → AI 用キーに PATCH 権限がない。人間に、作業中だけ PATCH を付けてもらうよう頼む（Hobby プランはキーが 2 つまでのため、作業後に外す）。アプリ用のキーは使わない。
- 書き込み中にエラー → それまでに書いた ID と欄を報告し、残りは書かない。
- 人間が管理画面で同じコンテンツの下書きを編集中のときは、下書きが重なる。依頼に心当たりがあれば先に人間に確かめる（API からは下書きの有無が見えない）。

## 再利用先

#145 の P7 実演、新しいお知らせを登録したあとの翻訳、言語を足したとき（欄を追加して接尾辞を変えるだけ）。
