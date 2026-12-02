---
name: microcms-swift-model-sync
description: microCMS のスキーマスナップショット（microcms-schema-inspect の出力）をもとに、Swift の Codable 型（Entity）を実サービスの定義に合わせて追加・修正し、実レスポンス 1 件を使ったデコードテストを書く。「モデルを更新して」「Codable を実際のスキーマに合わせて」「新しいフィールドを追加して」「デコードに失敗する」「titleJa に変わった」といった依頼、および microCMS のフィールド変更を iOS アプリに反映するときに使う。
---

# microcms-swift-model-sync

スキーマから Swift 型を**機械的に**導く。型の対応は `references/type-mapping.md` に従い、裁量で変えない。

## 前提

- 最新のスキーマスナップショット `docs/evidence/schema/*.json` があること。なければ先に `microcms-schema-inspect` を実行する（古いスナップショットから作業しない）。
- ビルド・テストは README の「セットアップ」のコマンドを使う（`CLAUDE.md` があればそちらでもよい）。

## 手順

1. スナップショットの対象 API の `apiFields` を読み、フィールドごとに `references/type-mapping.md` で Swift 型を決める。
   - `required: true` → 非 Optional、それ以外 → Optional。任意フィールドは未入力時にキーが省略される場合と空値の場合があるので、どちらでもデコードできる Optional にする。
   - `relation` → 参照先 API の型をネスト（参照先の型もこの Skill で同期する）。
   - 対応表にない `kind` は**実装せず**、質問として列挙する。
2. 既存の型（`ios/ServiceAnnouncement/Entity/*.swift`）との差分を作る。Swift 側のプロパティ名を変えたい場合は `CodingKeys` で対応づけ、JSON キーは実スキーマの `fieldId` をそのまま使う。
3. 日付（`createdAt` 等の `date` 種別とシステム日時）は `microCMSJSONDecoder` の既存戦略で復号する前提にする。
4. デコードテストを 1 本書く。
   - 可能なら `mcp__microcms__microcms_get_list`（`limit: 1`）の実レスポンスをそのままフィクスチャにする（架空データのみ。サービス ID・キーは含めない）。
   - コンテンツが 0 件なら、スキーマから組み立てた合成 JSON を使い、テスト名かコメントに「合成」と明記する。
   - 任意フィールドが欠けたケース（キー省略）も 1 ケース入れる。
5. `xcodebuild test` を実行して結果を報告する。

## 判断基準

- スナップショットの全フィールドが型に存在し、必須/任意が一致している。
- テストが通る。通らない場合は原因（型の不一致、日付形式、キー名）を特定して直す。推測で `try?` に逃げない。

## 出力

- フィールド → Swift プロパティの対応表（fieldId / kind / required / Swift 型 / 備考）
- 変更した型とテストのファイル一覧
- `xcodebuild test` の結果（実行した / 通った / 失敗の内容）
- 未対応の `kind` や判断を要する点の一覧

## 失敗時

- スナップショットがない / 古い: 止めて `microcms-schema-inspect` を先に実行する。
- 未知の `kind`: 実装せず質問に回す。
- 実レスポンスが取れない（権限・0 件）: 合成フィクスチャで進め、「実レスポンス未検証」と報告に書く。

## 再利用先

T1（初回同期）、T3（`titleEn` / `descriptionEn` 追加後の再同期。修正なしで使えたかを `docs/skills/README.md` の使用履歴に記録する）。
