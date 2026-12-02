# 証拠の索引

秘密情報（API キー、トークン、サービス ID）、個人情報、実運用コンテンツは置かない。スクリーンショットはマスクしてから保存する。

## Phase 1 で取得した外部情報（取得日: 2026-11-15 JST）

| 対象 | URL | 確認した内容 |
|---|---|---|
| microCMS カレンダー | https://qiita.com/advent-calendar/2026/microcms | 参加条件、各賞の対象、選出方法、発表日、枠の状況（25 中 18 埋まり、最短の空きは 12/13）。本文は約 10 万字で、末尾は別取得で補完 |
| プレゼントカレンダー紹介 | https://blog.qiita.com/adventcalendar-2026-presents/ | 開催期間、イベントの流れ、賞品 |
| プレゼントカレンダー一覧 | https://qiita.com/advent-calendar/2026/present-calendar | カレンダー名、URL、賞品 |
| 2025 年結果発表（過去事例） | https://blog.qiita.com/adventcalendar-2025-presents-winners/ | 昨年の AI × microCMS 賞の講評 |
| microCMS MCP ドキュメント | https://document.microcms.io/mcp-server/microcms-mcp | 22 ツール、エンドポイント、認証、クライアント別設定、制約、ベータ |
| リモート MCP 公開ブログ | https://blog.microcms.io/remote-mcp-server | 公開日、権限の扱い、Webhook、IP 制限 |
| ローカル MCP（OSS） | https://github.com/microcmsio/microcms-mcp-server | 今後原則更新なし、リモート版推奨 |
| 公式 Agent Skills | https://github.com/microcmsio/skills | 収録 Skill、導入方法、iOS 向けなし |
| クエリパラメータ対応表 | https://document.microcms.io/en/content-api/content-api-query | フィールド種類ごとの `filters` / `orders` 対応 |
| 制限事項 | https://document.microcms.io/en/manual/limitations | レート制限、サイズ上限、CDN |
| マネジメント API | https://document.microcms.io/management-api | スキーマ取得 API、ベータ |
| API キー | https://document.microcms.io/en/content-api/x-microcms-api-key | 権限設定の存在 |
| 料金 | https://microcms.io/en/pricing | Hobby は 5 API まで |
| スキーマ機能 | https://microcms.io/en/features/schema | テキストフィールドのパターン検証・ユニーク |
| テンプレート掲載申請 | https://templates.microcms.io/application | チェックリスト、**受付一時停止中** |
| iOS チュートリアル | https://document.microcms.io/en/tutorial/ios/ios-getting-started | 公式 iOS SDK の存在 |

Web ページは要約取得であり、原文の全文を保存してはいない。記事執筆時と公開直前に一次情報を再確認する。

## Phase 1 で取得したローカル情報

| 対象 | 方法 | 記録先 |
|---|---|---|
| 元リポジトリ | `git clone`、`git log`、全ソース読解 | `docs/phase-1/current-state-and-tech-debt.md` |
| プロジェクト設定 | `project.pbxproj` の `grep` | `docs/phase-1/repository-and-environment.md` |
| Mac の環境 | フォルダー名のみ（コマンド実行不可） | 同上 |

## 今後の置き場所

```
docs/evidence/
  environment-<日付>.md      scripts/collect-env.sh の出力
  schema/                    MCP で取得したスキーマスナップショット
  mcp/                       ツール一覧・実行例
  microcms/                  設定画面（マスク済み）
  screenshots/before|after/  同一条件の画面
  recordings/                CMS 変更の反映収録
  skills-usage.md            Skill の使用履歴
docs/experiments/runs/<ID>/  A/B 実験の試行記録
docs/decisions/              Phase 2 以降の意思決定記録
```
