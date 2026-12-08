# 2026-12-08: 画像最適化と Git 履歴整理（事後記録）

## 目的と情報源

上郷ノーティボーイズのサイトでは長年にわたり CMS からスマートフォン等の写真を原寸で登録してきた。画像の肥大化と clone の負荷を抑え、次回は技術担当者一人でも同じ手順で安全に対応できるようにする。投稿者の操作や公開 URL、Hugo / Netlify / Decap CMS の構成は変えない。

この記録は 2026-12-08 の GitHub ファイル一覧調査、LMDE 上の端末出力、実施時の判断・検証結果に基づいて事後に作成した。記録にない実測値や確認結果は補わない。以下の旧コミット ID は当時の照合用であり、履歴変更後のリポジトリで再利用しない。現行の再実行手順は [maintenance.md](../maintenance.md) を使用する。

## 初期調査

| 形式 | 件数 | Git blob の論理容量（B） |
| --- | ---: | ---: |
| JPG | 2,768 | 3,379,286,194 |
| JPEG | 1 | 1,250,200 |
| PNG | 17 | 8,311,121 |
| 合計 | 2,786 | 3,388,847,515 |

JPEG がほぼ全量を占め、1 MiB 以上の画像だけで約 84% の容量を占めていた。最大は `site/content/img/xzlz9285.jpg` の 12,906,950 B。初期値は当時の main の GitHub ファイル一覧による全ラスター画像の論理容量で、後述する `du -sh site/content/img` のディスク使用量とは測定対象・方法がわずかに異なる。

Hugo 0.165.0 Extended、Netlify、Decap CMS 3.15.1 を使用。`site/layouts/partials/progressive-image.html` は 1200x900 の加工画像と 20 px 幅のプレビューを生成し、`site/config.yaml` は画質 50 を指定していた。一方、CMS の media_folder は `site/content/img` であり、大きな原本が Git に入る。トップページには直接画像を参照する箇所もある。今回の目的は配信時の改修ではなく、現在の画像と Git 履歴の縮小。

## Phase 1: 画像最適化ツール

画像の拡張子やパスを保ったまま JPEG を変換する `bin/optimize-images` を作成（当時のパス）。ImageMagick を使用し、dry-run を既定とする。適用時は clean checkout と Git 管理外の新規バックアップを要求する。画質 82 / 77 / 72、長辺 1920 px、目安 300 KiB、上限 500 KiB、縮小下限 1200 px。EXIF の向き補正、sRGB 変換、メタデータ削除を行い、既に小さい JPEG、PNG、その他の形式は変更しない。

LMDE 上のテストで 2500x1700 の合成 JPEG が 4,694,325 B → 480,535 B となった。dry-run、バックアップ、空白を含むファイル名、既存画像の維持、clean checkout ガード、再実行時のスキップを確認した。

判断の詳細は [ADR 0001](../adr/0001-manual-image-optimization.md)。

## Phase 2: 実画像の圧縮

`mnishiguchi/dev` でツールを先にコミットし、画像変更を別コミットとして作成。1,717 ファイルを変更（テキストの差分は 0 行）。

| 画像 | 変更前（B） | 変更後（B） |
| --- | ---: | ---: |
| xzlz9285.jpg | 12,906,950 | 449,532 |
| lyle2906.jpg | 6,013,778 | 268,316 |
| tdmae3748.jpg | 3,799,305 | 268,382 |
| メンバー募集.jpg | 1,692,563 | 459,360 |
| 初会2021①.jpg | 1,987,554 | 460,395 |

圧縮後の `du -sh site/content/img` は 906M、`.git` は 3.2G。`git count-objects -vH` は pack 3.16 GiB、20,350 packed objects。画像の初期論理容量との概算比較では約 72% 削減だが、厳密な同条件比較ではない。Git 履歴に原本が残るため、通常の GC だけでは目的を達成できない。

画像変更コミット（旧履歴）: `965e457f53d9beb5e23a0a953e91e1cf1055839a` — `chore: optimize existing website images`。

Hugo ビルド成功（521 pages、2,779 non-page files、15 static files、530 processed images、1 alias、2,087 ms）。最適化済み画像を main に反映した。途中、先に履歴整理ブランチを作ったため main に画像がない状態になったが、画像専用コミットを main に取り込んだ後、`git merge-base --is-ancestor` の終了コード 0 を確認した。

## Phase 3: 履歴整理ツールと隔離実行

### 対応関係の確定

`git-filter-repo` が開発環境で利用できなかったため、Python 標準ライブラリと native Git の fast-export / fast-import で限定置換を実装。合成リポジトリで merge topology、メッセージ、現在ツリー、対象外パス、原本の物理的な pruning を検証した。

実リポジトリの dry-run 結果:

| 項目 | 値 |
| --- | ---: |
| 変更パス | 1,717 |
| 一意の原本 blob | 1,715 |
| 原本の論理容量 | 3,117,044,627 B |
| 置換先の論理容量 | 671,706,267 B |
| 差 | 2,445,338,360 B |

差は論理 blob 容量であり pack 削減量の予測ではない。履歴整理ツールを main に通常 push し、旧 main が `15bc2723d490e8695981b5633522e216c82b929f` であることを確認した。

### 非公開バックアップ

20261208-155833 の独立した mirror を作成。22,088 objects、受信 3.78 GiB。`git fsck --full --no-dangling` 成功。live remote と backup の ref 一覧の diff は終了コード 0。ディスク空き容量は 639 GiB。バックアップはリポジトリ外で保管し、公開しない。CMS 編集停止は作業上の前提としたが、実際の停止状況を示す独立した記録はない。

### 初回の隔離実行

旧 `bin/compact-git-history --commit 965e457f --apply --backup ... --output ...` を実行し、main 専用クローンで rewrite と GC を行った。

| 項目 | 初回結果 |
| --- | ---: |
| pack 変更前 | 4,067,032,850 B |
| pack 変更後 | 2,586,095,414 B |
| 削減 | 1,480,937,436 B（36.4%） |
| 置換ファイルレコード | 1,723 |
| 残存する選択原本 blob | 747 |
| packed objects | 21,113 |
| コミット数 | 3,262 |

最新ツリー `996f214e1052b979d560d4b1823a07cd93c63d22` は完全一致。初回 rewrite main は `ce3ce86c455e4157547b4e36896d80b6b789919b`。Hugo 521 pages、530 processed images。公開はまだ行わなかった。

途中で事後に `verify-compact-git-history pre` を実行し、`FAIL: Output already exists; choose a new path` が出た。これは正常なガードであり、出力の作り直しは不要。`post` を実行し `POST-CHECK PASSED.` を確認した。

### 残存 747 blob の原因調査

`audit-compact-git-history` を作成し、残存する原本の全歴史パスと現在パスを照合。747 件のすべてが旧 `site/content/images/` の JPEG であり、現在のツリーには該当原本が存在しなかった。歴史上の別パスで参照され続けていたことが原因。

残存原本の論理容量 1,619,532,263 B、既知の置換先との差 1,332,025,180 B。旧ディレクトリも対象に加えることを決定し、別用途のファイルは変更しないルールを維持した。初回出力を残し、原本のバックアップと元の main から新しい出力を生成した。

### 拡張した隔離実行

新しい出力先 `website-compact-20261208-155833-expanded` を指定。pre-check が成功した後、一度ダウンロードしたスクリプトのファイルが存在せず実行できなかった（`No such file or directory`）。スクリプトを取得して再実行した。原本・初回出力は変更していない。

| 項目 | 拡張結果 |
| --- | ---: |
| 対象ディレクトリ | img/ と images/ |
| 置換ファイルレコード | 2,484 |
| 残存する選択原本 blob | **0** |
| packed objects | 20,365 |
| pack 変更後 | 1,005,398,189 B |
| pack 削減量 | 3,061,634,661 B（75.3%） |
| pack 容量の表示 | 959.37 MiB |
| コミット数 | 3,262（merge 0） |

最新ツリーは同じ `996f214e1052b979d560d4b1823a07cd93c63d22`。拡張 rewrite main は `57d5972213ddc057d2e664a7af882b2fc891cc6c`。事後検証と監査が成功し、production-mode Hugo ビルドは 521 pages、530 processed images、21,066 ms。目視確認も良好と報告された。

判断と制約は [ADR 0002](../adr/0002-isolated-history-compaction.md)。

## Phase 4: 本番 Git 履歴の公開

監査で remote main と `mnishiguchi/dev` に選択原本 1,715 件、`v2023` に 747 件が残っていた。GitHub の branch protection flag は false、active rules は空、open PR は空の応答。classic protection API は失敗したため、ルール不在の確証にはしなかった。

旧 main の完全 ID を lease として指定し、まず dry-run（成功）。次に同じ refspec で実 push を実行。958.82 MiB を送信し、remote の `refs/heads/main` が `57d5972213ddc057d2e664a7af882b2fc891cc6c` に一致することを確認した。通常の `--force` は使わなかった。

`mnishiguchi/dev` と `v2023` を個別に削除した（mirror に保存済み）。`git ls-remote --heads origin` で main のみと確認。旧作業クローンを非公開バックアップディレクトリへ退避し、同じ作業パスに fresh clone を作成した。20,365 objects、受信 958.89 MiB。旧履歴を新しい main に merge していない。

## Phase 5: 保守ツールの統合

旧 bin/ に optimizer、compactor、verify、audit を統合。両歴史ディレクトリの対応、未マージ最適化コミットの拒否、整理済みコミットの拒否、backup と ref の検証を取り込んだ。LMDE で 4 テストスイートすべて PASS。意図的な FAIL は負のテストであり、実作業のエラーではない。Hugo はテストで mock、実際のビルドは Phase 3 で確認済み。

`7e2065c217e36feaccdf59d78f43056b33e3cc98` — `feat: consolidate image and Git history maintenance tools` を fast-forward push。8 files changed、574 insertions、55 deletions。作業ブランチ削除済み。

## 最終結果・今後の注意

- 現行画像 1,717 件を圧縮、画像ディレクトリ約 906 MiB。
- 選択原本 1,715 件すべてを main 履歴から除去、pack 75.3% 減。
- 3,262 コミットと公開直前の最新ツリーを保持。古いコミット ID は変更された。
- 実際の fresh clone の受信容量は約 959 MiB。GitHub 側の内部 PR ref・フォーク・キャッシュ等の保持やストレージ解放は未確認。
- 公開後の Netlify 本番デプロイと CMS の実投稿確認は、この記録の情報源では未確認。運用上の確認を別途行う。
- 原本写真・mirror・旧作業クローンは非公開のまま維持する。バックアップ削除を自動化しない。
- 次回は新しい画像専用コミットを使う。上記の旧 SHA や出力パスを再利用しない。容量が許容できれば画像圧縮だけで十分。

現行手順は [maintenance.md](../maintenance.md)。ツール入口の整理は [別作業記録](20261208-maintenance-tools.md) を参照する。
