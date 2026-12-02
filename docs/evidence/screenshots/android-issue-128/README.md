# #128 修正後（2026-11-19）

撮影条件は `../android-issue-61/README.md` と同じ（Android 11 エミュレーター、広い画面は `wm size 2560x1600`・`wm density 320`）。修正前は `../android-issue-61/twopane-*.png`。

| 画像 | 確認したこと |
|---|---|
| `twopane-empty-ja-{light,dark}.png` | ペインの隙間と未選択ペインが一覧と同じ M3 の背景色（灰色が出ない） |
| `twopane-detail-ja-{light,dark}.png` | 選択時も隙間が灰色にならない |
| `list-ja-dark.png`、`detail-ja-dark.png` | スマートフォン幅（1 ペイン）は修正前と同じ |
