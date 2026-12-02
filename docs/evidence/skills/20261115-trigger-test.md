# Skill 発動テスト — 2026-11-15 (JST)

Claude Code 2.1.325、`claude -p --output-format stream-json --verbose --strict-mcp-config`（MCP 設定は `.mcp.json` と同内容）。依頼文に Skill 名は含めない。許可ツールを絞っているため、Skill が許可外のツールを使おうとした試行は途中で止まる。ここで見るのは**発動したか**だけ。全試行を残す。

| # | 対象 | 発動 | 最初のツール呼び出し | 最大ターン | 備考 |
|---|---|---|---|---|---|
| 1 | schema-inspect | あり | Skill(microcms-schema-inspect) | 12 | 末尾まで実行。スナップショット `docs/evidence/schema/20261115-1307.json` を自分で保存し、差分表を出力 |
| 2 | model-sync | なし | Bash | 3 | 発動せず。許可外の Bash を繰り返しターン上限。「まだコードは書かないで」という依頼が探索に流れたと推定（E） |
| 3 | model-sync | あり | Skill(microcms-swift-model-sync) | 3 | 最初の呼び出しで発動。その後、許可外の MCP ツールを試みてターン上限（発動確認としては成立） |

結論: 2 Skill とも自然文で発動する。ただし `model-sync` は「進め方だけ教えて、コードは書かないで」のような依頼では発動しなかった（1/2）。description の見直しは T1 実施後の使用履歴を見てから判断する（今は変更しない）。

## 試行 1: schema-inspect

- 依頼文: リポジトリの microcms-template.json と、いま動いている microCMS の実サービスの定義がずれていないか確認して、ずれがあれば表にまとめてください。
- 許可ツール: Skill, Read, Glob, Grep, Write, Bash(python3 -I *), MCP get_api_list / get_api_info
- 発動: ['microcms-schema-inspect']
- ツール呼び出し順: Skill(microcms-schema-inspect), ToolSearch, Bash, mcp__microcms__microcms_get_api_list, mcp__microcms__microcms_get_api_info, mcp__microcms__microcms_get_api_info, Bash, Bash, Write, Bash, Grep
- turns: 13, cost_usd: 0.6705
- 最終出力（抜粋）:

```
**結論：ずれています。差分は 10 件です（2 API・実サービス側 8 フィールドを比較）。** `microcms-template.json` は upstream テンプレート当時の定義のままで、実サービスは日本語/英語対応とカテゴリ拡張が入った状態です。

## 差分表（Confirmed：MCP 取得値）

| endpoint | fieldId | 状態 | リポジトリ（microcms-template.json） | 実サービス | 備考 |
|---|---|---|---|---|---|
| announcements | `title` | リポジトリにのみ存在 | text（必須） | — | `titleJa` に改名されたと推定 |
| announcements | `titleJa` | 実サービスにのみ存在 | — | text（必須） | |
| announcements | `description` | リポジトリにのみ存在 | textArea（必須） | — | `descriptionJa` に改名されたと推定 |
| announcements | `descriptionJa` | 実サービスにのみ存在 | — | textArea（必須） | |
| categories | `name` | リポジトリにのみ存在 | text（任意） | — | `nameJa` に改名されたと推定 |
| categories | `nameJa` | 実サービスにのみ存在 | — | text（必須） | 必須に変わっている |
| categories | `nameEn` | 実サービスにのみ存在 | — | text（任意） | |
| categories | `color` | 実サービスにのみ存在 | — | text（任意） | パターン `^#[0-9A-Fa-f]{6}$` |
| categories | `sortOrder` | 実サービスにのみ存在 | — | number（任意） | |
| categories | `isVisible` | 実サービスにのみ存在 | — | boolean（任意） | 初期値 false |

- 一致しているのは `announcements.category`（relation・必須・参照先 `categories`）だけです。
- API の構成（`announcements` / `categories`、どちらもリスト形式）は一致しています。
- 表示名の違い（「お知らせ」→「ANNOUNCEMENTS」、「カテゴリ」→「カテゴリー」など）は判定基準どおり差分に数えていません。

## 影響箇所（Inferred：コードの grep による推定）

Swift 側も旧フィールド名のままなので、**実サービスのレスポンスは現状デコードに失敗するはずです**（実機では未確認）。

- `ServiceAnnouncement/Entity/News.swift:5-6` — 必須の `title` / `description` がレスポンスに存在しない
- `ServiceAnnouncement/Entity/Category.swift:5` — 同じく `name` が存在しない
- `ServiceAnnouncement/ContentListView.swift:24,38`、`ContentDetailView.swift:7,14,25`、`CategoryFilterView.swift:26,32` — 上記プロパティの表示箇所
- `ServiceAnnouncement/ContentListView.swift:126` — `color` は Swift 側の computed property で、CMS の `color` フィールドは未使用
- `ServiceAnnouncementTests/DecodingTests.swift:15-21,36-37` — フィクスチャが旧フィールド名のまま
- `sortOrder` / `isVisible` / `nameEn` を参照するコードはありません

## スナップショット

- `docs/evidence/schema/20261115-1307.json` に保存しました（未コミット）。
- 同日 11:25 のスナップショットと内容は同一で、その後のスキーマ変更はありません。

## 次の一手

`microcms-template.json` を実サービスに合わせるには、管理画面からのエクスポートし直し
```

## 試行 2: model-sync

- 依頼文: ServiceAnnouncement/Entity 配下の Codable 型を、実際の microCMS のスキーマに合わせて更新したいです。進め方を確認したいので、まだコードは書かないでください。
- 許可ツール: Skill, Read, Glob, Grep
- 発動: []
- ツール呼び出し順: Bash, Bash, Bash, Grep, Bash, Bash, Bash
- turns: 4, cost_usd: 0.441
- 最終出力: なし（ターン上限で終了）

## 試行 3: model-sync

- 依頼文: microCMS 側で announcements のフィールドが title から titleJa に変わり、categories にも nameJa や color が増えました。iOS アプリの Entity の Codable 型をこの新しいスキーマに合わせて更新してください。
- 許可ツール: Skill, Read, Glob, Grep
- 発動: ['microcms-swift-model-sync']
- ツール呼び出し順: Skill(microcms-swift-model-sync), Bash, ToolSearch, Read, Read, Glob, mcp__microcms__microcms_get_api_info, mcp__microcms__microcms_get_api_info, mcp__microcms__microcms_get_list
- turns: 4, cost_usd: 0.3858
- 最終出力: なし（ターン上限で終了）
