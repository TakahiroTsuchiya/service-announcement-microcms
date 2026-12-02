# Android 版の大画面対応：Adaptive app quality の Tier 3・Tier 2（#165・#166、2026-11-20）

Android の [Adaptive app quality](https://developer.android.com/docs/quality-guidelines/adaptive-app-quality) ガイドラインのテスト ID（`T-…`）ごとに、テストケースと結果と証跡をまとめる。ガイドの Tier は 1 が最上位で、Tier 3 が Google Play の最低ライン。

## 判定

| Tier | 判定 | 補足 |
|---|---|---|
| Tier 3（Adaptive ready） | **満たす** | 修正 2 件: 絞り込みのシートが回転で閉じる、ウィンドウを狭めると閉じる（どちらも修正前後の画像あり） |
| Tier 2（Adaptive optimized） | **満たす（Ctrl+A を除く）** | 本文の選択・コピー、拡大・縮小、Esc を追加。Ctrl+A（すべて選択）は Compose の `SelectionContainer` が対応しておらず未対応。すべて選択は選択メニューから行える |

## 撮影・試験の条件

| 項目 | 値 |
|---|---|
| ビルド | `feature/issue-165-android-adaptive-tier`、Debug。修正前は develop（982cd58） |
| エミュレーター | Android 17（API 37.2、google_apis_playstore arm64）、`-no-window -no-snapshot` |
| 端末 | スマートフォン Pixel 8a（1080×2400）、折りたたみ Pixel Fold（内側 2208×1840・外側 1080×2092）、タブレット Medium Tablet（2560×1600） |
| ガイドの 1:1・4:3 の内側画面 | Pixel Fold の内側で `wm size`・`wm density` を変えて再現（802×802dp、1024×768dp） |
| 分割画面 | `dumpsys activity service SystemUIService WMShell splitscreen moveToSideStage`（設定アプリと並べる）。サイズ変更は境界線をドラッグ（`input swipe`） |
| フリーフォーム（デスクトップのウィンドウ表示の代わり） | `settings put global enable_freeform_support 1` のあと `am start --windowingMode 5`、サイズ変更は `am task resize`。このエミュレーターのイメージにはデスクトップモードがない（WMShell の `desktopmode` は未実装） |
| 外部入力 | `input keyboard` / `input mouse` / `input stylus`（`hw.keyboard=yes`） |
| 言語・外観 | アプリの言語は日本語（`cmd locale set-app-locales`）。ライト（ダークはデグレ確認のみ） |
| ステータスバー | SystemUI のデモモード（9:41） |

画面に API キー・サービスドメインは出ない。コンテンツは架空のサンプルのみ。

## 自動テスト（Compose の UI テスト）

`android/app/src/androidTest/.../AdaptiveQualityTest.kt`。エミュレーターで `./gradlew connectedDebugAndroidTest`。Pixel 8a（Android 17）で **8 件すべて成功**。単体テスト（`testDebugUnitTest`）も成功。

| テスト | ガイドのテスト | 確かめること | 修正前のコードで実行 |
|---|---|---|---|
| `filterSheetSurvivesRecreation` | T-Config_State | 絞り込みのシートを開いて印を付け、作り直し（回転などと同じ保存と復元）のあとも開いていて、印が残る | **失敗**（シートが閉じる） |
| `listScrollPositionSurvivesRecreationAndDetail` | T-Config_State | 一覧のスクロール位置が、作り直しと、詳細を開いて戻る往復のあとも残る | 成功（もともと満たす） |
| `touchTargetsAreAtLeast48dp` | T-Touch_Targets | 押せる要素すべての押せる範囲が 48dp 以上（シートを開いた状態） | — |
| `keyboardOpensAnAnnouncement` | T-Keyboard_Navigation | Tab で一覧の行にフォーカス、↓ で次の行、Enter で詳細が開く | — |
| `escClosesTheFilterSheet` | T-Keyboard_Exit | Esc で絞り込みのシートが閉じる | —（今回足した機能） |
| `ctrlWheelAndPinchZoomTheDetail` | T-Content_Zoom | Ctrl＋マウスホイール、ピンチで詳細の文字が大きくなる（件名の高さで判定） | —（今回足した機能） |
| `hoverShowsAState` | T-Hover_States | マウスを重ねた行の見た目が変わる（画素を比較） | — |
| `selectAndCopyTheDetail` | T-Keyboard_Shortcuts | 長押しで本文を選択し、Ctrl+C でクリップボードに入る | —（今回足した機能） |

## Tier 3 のテストケースと結果

### Config_Changes — T-Config_Orientation（画面いっぱいに表示、はみ出し・互換モードなし）

| 端末・状態 | 結果 | 証跡 |
|---|---|---|
| スマートフォン 縦（1 ペイン）・横（2 ペイン） | OK | `t3-orientation-phone.png` |
| 折りたたみ 展開（2 ペイン）・閉じる（外側、1 ペイン）・1:1・4:3 | OK。1:1（802dp）は 1 ペイン、4:3（1024dp）は 2 ペイン | `t3-orientation-foldable.png` |
| タブレット 横（2 ペイン）・縦（1 ペイン） | OK | `t3-orientation-tablet.png` |
| 分割画面（半分・広げる・回転） | OK | `t3-orientation-split.png` |
| フリーフォーム（小・大・横長のウィンドウ） | OK。黒帯（互換モード）なし | `t3-orientation-freeform.png` |

### Config_Changes — T-Config_State（状態が残る）

| 操作 | 結果 | 証跡 |
|---|---|---|
| スマートフォン: 一覧をスクロール → 横 → 縦 | OK。表示位置が残る | `t3-state-phone-scroll.png` |
| スマートフォン: 横で選択 → 縦 | OK。選んだお知らせの詳細が出る | `t3-state-phone-selection.png` |
| スマートフォン: シートで印を付ける → 横 → 縦（上段 = 修正前、下段 = 修正後） | **修正前はシートが閉じる → 修正後は開いたまま、印も残る** | `t3-state-phone-sheet-light.png`、`t3-state-phone-sheet-dark.png` |
| 折りたたみ: 展開で選択 → 閉じる → 展開 | OK。選択が残る | `t3-state-foldable-selection.png` |
| 折りたたみ: 展開でシート → 閉じる → 展開 | OK。シートと印が残る | `t3-state-foldable-sheet.png` |
| 折りたたみ: 閉じてスクロール → 展開 | OK。表示位置が残る | `t3-state-foldable-scroll.png` |
| 分割画面: 広げてシート → 狭める（上段 = 修正前、下段 = 修正後） | **修正前はシートが閉じる → 修正後は残る**（選択中で一覧のペインが隠れるため。シートを画面全体の持ち物にして直した） | `t3-state-split-sheet.png` |
| フリーフォーム: 大きくしてシート → 小さく（上段 = 修正前、下段 = 修正後） | **同上** | `t3-state-freeform-sheet.png` |

### Config_Combinations — T-Config_Combinations

| 操作 | 結果 | 証跡 |
|---|---|---|
| 折りたたみ: 選択 → 回転 → 閉じる → 展開 | OK。選択が残る | `t3-combinations-foldable.png` |
| 分割画面: 選択 → 広げる → 回転 → 戻す | OK。選択が残る | `t3-combinations-split.png` |

### Multi-Window_Functionality — T-Multi-Window_Functionality

| 操作（分割画面） | 結果 | 証跡 |
|---|---|---|
| 一覧から詳細、絞り込みのシート、引っ張って更新 | OK。すべて使える | `t3-multiwindow-split.png` |

### Mouse_Trackpad_Basic・Stylus_Basic

| テスト | 操作 | 結果 | 証跡 |
|---|---|---|---|
| T-Mouse_Trackpad_Basic | ホイールで一覧をスクロール、行をクリックで詳細、シートのチェックボックスをクリック | OK | `t3-mouse.png` |
| T-Stylus_Basic | スタイラスでスクロール、行をタップで詳細 | OK | `t3-stylus.png` |

### 対象外（根拠）

| 要件 | 根拠 |
|---|---|
| Multi-Resume（T-Multi-Window_Focus・Resources） | 再生や継続して更新する処理、カメラ・マイクがない |
| Camera_Preview・Media_Projection | カメラ・画面共有がない |
| Keyboard_Input・Stylus_Text_Input | 文字の入力欄がない |

## Tier 2 のテストケースと結果

| 要件・テスト | 操作 | 結果 | 証跡 |
|---|---|---|---|
| Responsive_adaptive_layouts — T-Layout_Flow | スマートフォン・折りたたみ・タブレット・分割画面・フリーフォームで表示 | OK。広さに応じて 1 ペイン／2 ペイン（`NavigableListDetailPaneScaffold`） | Tier 3 の `t3-orientation-*.png` |
| UI_Secondary_Elements — T-Layout_Flow | タブレットでシートを開く | OK。シートは横いっぱいに伸びない（M3 の最大幅） | `t2-layout-tablet-sheet.png` |
| Touch_Targets — T-Touch_Targets | UI テスト | OK | 自動テスト |
| Drawable_Focus — T-Drawable_Focus | 独自に描いた押せる要素はない。標準部品のフォーカス表示を確認 | OK | `t2-keyboard-navigation.png` |
| Keyboard_Navigation — T-Keyboard_Navigation | Tab で 1 行目、↓ で 2 行目、Enter で詳細 | OK | `t2-keyboard-navigation.png`、自動テスト |
| Keyboard_Exit — T-Keyboard_Exit | 詳細で Esc → 一覧、シートで Esc → 閉じる | **追加して OK**。Esc はこの環境では Back として扱われない（設定アプリでも同じ）ため、アプリで扱う。一覧で Esc を押してもアプリは閉じない | `t2-keyboard-exit.png`、自動テスト |
| Keyboard_Shortcuts — T-Keyboard_Shortcuts | 本文を長押し（マウスはドラッグ）で選択 → Ctrl+C | **追加して OK**（コピー・すべて選択のメニューも出る）。**Ctrl+A は未対応**（`SelectionContainer` が扱わない） | `t2-keyboard-shortcuts-copy.png`、自動テスト |
| Content_Zoom — T-Content_Zoom | 詳細で Ctrl＋ホイール、ピンチ（0.5〜3 倍） | **追加して OK**。文字だけ大きくなり、行は折り返し直す。カテゴリーのバッジは大きさを変えない | `t2-content-zoom.png`、自動テスト |
| Hover_States — T-Hover_States | マウスを行に重ねる | OK（M3 の標準の表示） | `t2-hover.png`、自動テスト |

対象外: Context_Menus（独自のメニューなし。本文の選択メニューは標準）、Keyboard_Media_Playback（再生なし）、Keyboard_Send（送信なし）。

`t2-hover.png`・`t2-content-zoom.png`・`t2-keyboard-shortcuts-copy.png` の右側は UI テストが撮った画面（テスト用のデータ、端末の言語は英語）。`adb` の `input mouse` はホバー（ボタンを押さない移動）を送れず、ピンチと Ctrl＋ホイールも送れないため。

## デグレ確認（修正前 develop と修正後を、同じ手順で撮って比べた）

スマートフォン、ライトとダーク、縦と横（2 ペイン）。一覧・スクロール・選択・シート。比べたのは ffmpeg の PSNR。

| 画面 | 結果 |
|---|---|
| 一覧、スクロール後、回転後、選択、シートを開いた直後（ライト・ダーク各 7 画面） | ピクセル単位で同じ（PSNR は無限大。ライトの 3 画面はコールドブート直後でステータスバーの時刻・アイコンだけ違ったため、上端 140px を除いて比べた） |
| シートを開いて回転した後（ライト・ダーク各 2 画面） | 意図した違い（修正前は閉じる、修正後は開いたまま） |

分割画面とフリーフォームでも、修正前後で違うのはシートが残るかどうかだけ（`t3-state-split-sheet.png`、`t3-state-freeform-sheet.png`）。
