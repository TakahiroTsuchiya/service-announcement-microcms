# Issue #2: 検証用サービスのスキーマ・サンプルデータの実挙動（AI による読み取り確認）

記録日: 2026-11-15。サービス作成・スキーマ設定・コンテンツ投入は人間が管理画面で実施。AI はコンテンツ API（GET、アプリ用キー）で観測した。C=Confirmed（実測）/ U=Unconfirmed。コンテンツ本文は記録しない。

## 1. 投入状況（C）

| API | 公開件数 | 備考 |
|---|---|---|
| `categories` | 4（更新情報 / 障害情報 / イベント / メンテナンス） | 全件 `isVisible: false`。`nameEn` / `color` / `sortOrder` は全件未入力 |
| `announcements` | 10 | 全件に `titleJa` / `descriptionJa` / `category`。カテゴリー別件数の例: イベント 3 |

## 2. 確認事項の結果

| 確認事項 | 結果 | 確度 |
|---|---|---|
| 任意フィールド未入力時のレスポンス | **キーが省略される**（空文字や `null` ではない）。`categories` のキー集合は `id, nameJa, isVisible` ＋システム日時のみ | C |
| `isVisible`（真偽値）の `filters` | `isVisible[equals]false` → 4 件、`isVisible[equals]true` → 0 件、`isVisible[not_equals]false` → 0 件。値が入っていれば `equals` で絞れる | C |
| `orders=sortOrder` | 全件未入力時は順序不定。入力後（200 / 400 / 600 / 700）は昇順に並ぶ | C |
| 参照先フィールドでの絞り込み `category.isVisible[equals]true` | エラーにならず **0 件が返る**。全カテゴリーを true にした後の再観測（同日）でも 0 件 → 参照先フィールドでは絞り込めないことが確定 | C |
| `filters=category[equals]<id>` | 動作する（3 件） | C |
| `fields=id,titleJa,category.id,category.nameJa` | 参照先のフィールドも `.` で指定でき、レスポンスが縮む | C |
| ページング | `limit` 既定 10、`offset=10` で 0 件（総数 10） | C |
| コンテンツ ID | **自動生成の英数字**（例の形式: 11〜12 文字）。D-02 の「`event` / `maintenance` など意味のある ID」にはなっていない | C |
| コンテンツ ID の入力規則・後からの変更可否 | 未確認（管理画面の操作。人間が確認） | U |
| レスポンスヘッダー | CloudFront 経由、`ETag` あり、初回は `X-Cache: Miss from cloudfront`。`Cache-Control` は付かない | C |

## 3. 現行アプリ（改善前）への影響（C）

- アプリは `title` / `description` / `name` を必須としてデコードするため、`titleJa` 等しか返らない現在のレスポンスでは **デコードに失敗し、一覧が空になる**。実機の画面は `docs/evidence/screenshots/before/before-newschema-{light,dark}.png`（iPhone 17 / iOS 27.2、`main` = PR #17 マージ後のコード）。アプリのコンソール出力:

  ```
  fetch first contents error:  The data couldn’t be read because it is missing.
  ```

  `print(error.localizedDescription)` のため、どのキーが欠けたかは表示されない（エラー表示の改善は Issue #13）。
- カテゴリー色の `switch` はコンテンツ ID `event` / `service-disruption` / `release` を前提にしているため、自動生成 ID では全件が既定色になる。

## 4. 人間への依頼（Issue #2 の残り）

1. **`isVisible` を表示したいカテゴリーで `true` に**する（少なくとも 3 件 true、1 件 false にすると S3 の検証に使える）。
2. **`color`（`#RRGGBB`）と `sortOrder`（1, 2, 3…）を全カテゴリーに入力**する。`nameEn` は 2〜3 件だけ入れ、残りは空にする（フォールバックの検証用）。
3. **コンテンツ ID** を `event` / `maintenance` / `incident` / `release` のような意味のある ID にできるか確認する。既存コンテンツの ID を変更できない場合は、作り直すか、D-02 を「自動生成 ID を使う」に改める判断をお願いしたい。お知らせ側の参照も付け直しになるため、作り直す場合は早いほうがよい。
4. 上記の後に、AI が `orders=sortOrder` と `category.isVisible` の挙動を再観測する。

## 5. 再現コマンド

```bash
# 値は環境変数から。出力にサービス ID・キーを含めない
curl -s -H "X-MICROCMS-API-KEY: $MICROCMS_API_KEY" "https://$MICROCMS_SERVICE_ID.microcms.io/api/v1/categories?limit=100&filters=isVisible%5Bequals%5Dtrue"
```

## 6. 再観測（同日、人間の入力後）

| 項目 | 値 |
|---|---|
| `isVisible` | 4 件とも true |
| `sortOrder` | 200 / 400 / 600 / 700（`orders=sortOrder` で昇順に返る） |
| `nameEn` | 2 件入力（Maintenance, Events）、2 件未入力（キー省略） |
| `color` | **4 件とも未入力**（T2 の前に入力が必要） |
| コンテンツ ID | 自動生成のまま。管理画面では作成時に任意の ID を設定できることを人間が確認（`docs/decisions/0003`） |
| `filters=category.isVisible[equals]true` | 0 件（全件 true でも）→ 参照先フィールドでは絞り込めない（C） |
