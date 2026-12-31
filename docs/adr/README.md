# 設計・運用の判断（ADR）

ADR は、どの方法を選び、なぜそうしたかを残す記録です。将来、方法を見直すときに当時の理由を確認できます。

現在の手順は [maintenance.md](../maintenance.md)、実施結果は [worklog](../worklog/README.md) に記録する。ADR は選択肢、採用理由、制約、再検討条件を記録する。方針を変更するときは過去の判断を消さず、新しい ADR で置き換える。

| 番号 | 判断 | 状態 |
| --- | --- | --- |
| [0001](0001-manual-image-optimization.md) | CMS の操作を変えず、JPEG を手動で最適化する | 採用 |
| [0002](0002-isolated-history-compaction.md) | 対象 blob を限定し、隔離クローンで履歴整理する | 採用 |
| [0003](0003-just-and-tools.md) | `tools/` と `justfile` でローカル作業を統一する | 採用（実機検証待ち） |
| [0004](0004-maintenance-script-languages.md) | 保守スクリプトでシェルと Python を使い分ける | 採用 |

0001・0002 は 2026-12-08 の作業を振り返って記録したもの。
