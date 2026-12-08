# 画像ファイルと Git リポジトリの定期メンテナンス

## 方針

上郷ノーティボーイズのサイトでは、記事投稿者は従来どおり CMS から写真をアップロードする。画像形式や圧縮についての知識を求めない。技術担当者が必要に応じて手動で画像を整理する。Hugo、Netlify、Decap CMS の構成は変更しない。

2026-12-08 の調査では、main の画像ファイルは 2,786 件、合計約 3.39 GB（Git 履歴を含まない）だった。JPEG がほぼ全量を占める。写真の原本は必要に応じて非公開の領域で保管する。

## 画像の最適化

### 必要なツール

Git、Bash、ImageMagick 6 または 7。Hugo は既存のプロジェクトの指定バージョンを使う。

```sh
# Debian / LMDE
sudo apt install imagemagick
# Fedora
sudo dnf install ImageMagick
# macOS
brew install imagemagick
```

### 作業手順

CMS での更新がない時間帯に作業する。途中で CMS 更新が入った場合は、強制 push せず、最新の変更を取り込んで再確認する。

```sh
git switch main
git pull --ff-only
bin/optimize-images --dry-run
```

候補一覧を確認する。`--dry-run` はサイズ・寸法の調査のみで、変換後の容量は試算しない。

```sh
# 既存のディレクトリを指定せず、新しい名前を使う。
# バックアップ先の親ディレクトリは事前に用意する。
mkdir -p "$HOME/knb-private-backups"
bin/optimize-images --apply \
  --backup-dir "$HOME/knb-private-backups/images-$(date +%Y%m%d-%H%M%S)"
```

変更した画像の原本は Git 管理外のバックアップディレクトリに保存する。`HEAD` ファイルには処理前のコミット ID を記録する。バックアップには子どもの写真や位置情報等が含まれる可能性があるため公開しない。

```sh
git diff --stat
git status --short
hugo -s site --destination "$(mktemp -d)"
bin/server
```

ブラウザーでトップページ、最近の記事、過去の記事、チーム紹介、文字を含む募集画像などを確認する。縦長写真の向き、顔や文字の鮮明さ、画像リンク、既存の表示が変わっていないか確認する。変換できない画像があればスクリプトは非ゼロで終了するが、それ以前の変更は残る。候補を確認し、必要なら個別に復元する。

問題がなければコミットし、通常の push を行う。

```sh
git add site/content/img/
git commit -m "chore: optimize website images"
git push
```

Netlify のデプロイ成功と CMS の動作を確認する。処理後の画像容量とバックアップ場所を記録する。

### 変換ポリシー

| 項目 | 設定 |
| --- | --- |
| 対象 | Git 管理下の `site/content/img/` 内の JPEG |
| 処理条件 | 500 KiB 超または長辺 1920 px 超 |
| 長辺上限 | 1920 px（拡大しない） |
| 目標 | 300 KiB（画質優先の目安） |
| 許容上限 | 500 KiB（超える場合は原本を維持し要確認とする） |
| JPEG 品質 | 82、77、72 の順に試す |
| 縮小の下限 | 長辺 1200 px、または元の長辺が小さい場合はその寸法 |
| ファイル名・拡張子 | 変更しない |
| EXIF | 向きを補正してからメタデータを削除 |
| PNG・その他 | 変更しない |

すでに条件を満たす JPEG は再圧縮しない。したがって小さい JPEG のメタデータは削除されない。元より大きい画像や、許容上限を満たさない画像は置き換えない。色空間を sRGB に変換してプロファイルを削除するが、広色域画像では色が変化する可能性がある。写真の見た目は実際のサイトで確認する。

### 復元

コミット前に個別の画像を元に戻す場合は `git restore -- 'site/content/img/対象.jpg'` を使う。コミット後はバックアップにある同じ相対パスのファイルをコピーし、通常のコミットで修正する。画像以外の変更を巻き込む `git reset --hard` は不要。

### テスト

```sh
bash tests/optimize-images.sh
```

一時 Git リポジトリで実行するため、実際のサイトの画像は変更しない。

## Git 履歴の整理（別工程）

画像の圧縮をコミットしても、過去のコミットが参照する原本は Git に残る。現在の画像容量と Git オブジェクトの容量を分けて評価する。

```sh
du -sh site/content/img .git
git count-objects -vH
```

通常は画像の最適化だけで十分。履歴の整理は Git 容量が問題になった場合に限り、技術担当者が CMS の投稿を一時停止して実施する。

### ツールと制約

| コマンド | 役割 |
| --- | --- |
| `bin/optimize-images` | 現在の JPEG の調査・圧縮（既定は調査のみ） |
| `bin/compact-git-history` | 最適化コミットの解析・隔離クローンの履歴整理 |
| `bin/verify-compact-git-history` | 整理前後のバックアップ・ref・ツリー・ビルド確認 |
| `bin/audit-compact-git-history` | 残存原本 blob・過去のパス・リモート ref の調査 |

Git 2.47 系、Bash、Python 3.8 以上、ImageMagick 6 または 7、プロジェクト指定の Hugo を使う。`gh` は GitHub のルール・PR 調査時のみ任意。`git-filter-repo` は不要。検証は完全な通常のクローンで行う（shallow、partial clone、alternates、grafts、replace refs は非対応）。

- 最適化コミットは `main` の祖先で、親が一つ、変更が `site/content/img/` の JPEG のみであること。ツールの変更等とは別コミットにする。マージ時にこのコミットを失わないこと。
- 最適化前後の blob ID が一致する対応関係のみを使用する。履歴中の対象は `site/content/img/` と旧 `site/content/images/` の JPEG。別の写真、対象外のパス、他のファイル形式には手を加えない。
- 置換先は元より小さく 500 KiB 以下で、`main` から到達可能であること。画像内容の正当性は担当者が確認する。
- 最新のツリー ID とコミット数を維持する。過去の画像データは変更されるため、コミット ID や署名等は維持されない場合がある。過去の全ツリーの一致は目的ではない。
- `git fast-export --no-data` / `git fast-import` を利用し、隔離クローンのみを変更する。他ブランチ・タグ・PR ref の整理や公開は手動。自動 push は行わない。

### 1. 最適化コミットの指定

以下の履歴整理コマンドは、同じ Bash セッションで実行する例（Fish を使っている場合は `bash` で起動する）。各工程で結果を確認し、失敗した場合は次に進まない。以下の `read` には今回の画像最適化コミット ID を入力する。

```bash
git switch main
git pull --ff-only
git log -10 --oneline
read -r -p 'Image optimization commit: ' opt
git merge-base --is-ancestor "$opt" main
bin/compact-git-history --commit "$opt" --dry-run
```

前回の履歴整理で使った ID を再利用しない。旧コミット ID は書き換えにより失われることがあり、書き換え後の最適化コミットも差分が空になることがある。次回は新しい画像最適化コミットを指定する。変更のない場合は履歴整理を実施しない。dry-run の容量は論理 blob 容量であり、pack の削減量の予測ではない。

### 2. 非公開バックアップ

CMS 編集を停止し、Netlify のデプロイ先・GitHub の PR・ブランチ・タグ・保護ルールを確認する。`main` を最新にし、作業ツリーをクリーンにする。バックアップと隔離クローンはリポジトリの外に作成する。数 GiB 以上の余裕を確保し、一時ディレクトリの容量も確認する。

```bash
umask 077
mkdir -p "$HOME/knb-private-backups"
stamp=$(date +%Y%m%d-%H%M%S)
backup="$HOME/knb-private-backups/website-$stamp.git"
output="$HOME/knb-private-backups/website-compact-$stamp"
remote=$(git remote get-url origin)
git fetch origin
git merge --ff-only origin/main
git clone --mirror --no-local "$remote" "$backup"
bin/verify-compact-git-history pre "$backup" "$output" "$opt"
```

`PRE-CHECK PASSED.` を確認する。事前検証は live remote の広告 ref とバックアップの ref、`main` の ID、バックアップの独立性とオブジェクト整合性、出力先が新規であることを確認する。空き容量は表示のみ（十分かどうかは担当者が判断）。CMS 更新があった場合は新しいバックアップからやり直す。

### 3. 隔離クローンの作成と検証

```bash
bin/compact-git-history --commit "$opt" --apply \
  --backup "$backup" --output "$output"
bin/verify-compact-git-history post "$backup" "$output"
bin/audit-compact-git-history "$backup" "$output" "$opt" --github
```

`POST-CHECK PASSED.` と `AUDIT COMPLETE.` を確認する。後者は公開の承認ではない。出力先は `main` だけを持ち、remote 設定は存在しない。事後検証では最新ツリー、コミット数とマージコミット数、Git 整合性、production 設定の Hugo ビルドを確認する。隔離クローンでのみ GC が行われる。処理途中で失敗した場合は出力を未検証とし、再実行は別の出力先にする。

残存原本 blob があれば `--details` でパスを確認する。対象外のファイルに使われている場合は意図的に維持する。必要性を検討せず対象範囲を広げない。残存がゼロでも、他ブランチ等に古い履歴が残ることがある。`--github` の API 失敗や空の結果は権限・ルールの不在を保証しない。

ブラウザーでも表示を確認する（トップ、記事、チーム紹介、募集画像）。最新ツリーの一致は Git に依存する生成メタデータの完全一致までは保証しない。

```bash
# 別ターミナルで起動する場合は output の実際のパスを使用する。
hugo server -s "$output/site" --port 1314
```

### 4. 公開（手動、main のみ）

CMS 編集停止を継続する。GitHub の保護設定と強制 push の可否、PR・ブランチ・タグ、Netlify の依存関係を担当者が確認する。検証後にソースや出力が変わった場合は再検証する。

```bash
# 公開直前の再検証。ここで失敗したら push しない。
bin/verify-compact-git-history post "$backup" "$output"
old=$(git -C "$backup" rev-parse refs/heads/main)
new=$(git -C "$output" rev-parse refs/heads/main)
# 表示された旧・新 ID を事後検証の結果と照合する。
printf 'old=%s\nnew=%s\n' "$old" "$new"
git -C "$output" push --dry-run \
  --force-with-lease="refs/heads/main:$old" \
  "$remote" "$new:refs/heads/main"
```

上記が成功し、公開する ID とリモートが正しいことを確認した場合のみ、次を実行する。通常の `--force` や `--mirror` は使用しない。lease が拒否された場合は上書きせず中断する。

```bash
git -C "$output" push \
  --force-with-lease="refs/heads/main:$old" \
  "$remote" "$new:refs/heads/main"
git ls-remote "$remote" refs/heads/main
```

リモートの `main` が `$new` と一致することを確認する。旧履歴を参照する他ブランチやタグは、不要と判断できるものだけを個別に整理する（バックアップ済みであること、PR・デプロイ等の依存関係を確認）。GitHub の内部 PR ref、フォーク、キャッシュ等で旧オブジェクトが維持される場合がある。サーバー側容量の即時削減は保証されない。

### 5. 公開後の確認と復旧

古い作業クローンで `git pull` しない。バックアップへ退避し、新規クローンを別パスに作る。取得した `main`、ツリー ID、容量、Hugo ビルドを確認してから通常の作業パスに戻す。元のクローン、原本写真、mirror backup は非公開のまま保管する。

Netlify の本番デプロイとサイト表示を確認した後に CMS 編集を再開し、正当な記事更新が新しい `main` に反映されることを確認する。

万一旧履歴への復旧が必要な場合は CMS 編集を停止し、バックアップの整合性とリモートの最新 ID を確認する。公開後の追加コミットが存在する場合は、それを失わない復旧計画を別途立てる。リモートが公開直後の `$new` のままで、復旧の必要性を確認できた場合に限り、以下の dry-run を行ってから同じコマンドの `--dry-run` を外して実行する。

```bash
git -C "$backup" push --dry-run \
  --force-with-lease="refs/heads/main:$new" \
  "$remote" "$old:refs/heads/main"
```

復旧時も `--mirror` は使用しない。旧ブランチ・タグが必要なら個別に復旧する。履歴の書き換えは EXIF や個人情報を完全に消去する方法ではない。外部のクローン等に原本が残り得る。

## テスト

```bash
bash tests/optimize-images.sh
bash tests/compact-git-history.sh
bash tests/verify-compact-git-history.sh
bash tests/audit-compact-git-history.sh
```

すべて一時 Git リポジトリと合成データを使用する。検証スクリプトのテストは mock Hugo を使用するため、実際の Hugo ビルドはメンテナンス時に別途行う。GitHub API の実動作は現地で確認する。

## 2026-12-08 初回作業記録

- JPEG 1,717 件を最適化。画像ディレクトリは約 906 MiB（実測 `du -sh`）。
- 過去の画像格納先 `site/content/images/` を追加して再整理。選択原本 blob 1,715 件の残存は 0 件。
- 隔離クローンの pack 容量は 4,067,032,850 B から 1,005,398,189 B へ削減（約 75.3%）。コミット数 3,262、最新ツリーの一致を確認。
- production 設定の Hugo ビルド（521 ページ、530 処理画像）、目視確認に成功。
- `main` を `57d5972213ddc057d2e664a7af882b2fc891cc6c` へ lease 付きで更新。不要と判断された `mnishiguchi/dev`、`v2023` を削除。新規クローンの受信 pack は 958.89 MiB。
- GitHub 側の内部ストレージ解放と公開後の Netlify・CMS の動作確認については、この記録作成時点では未確認。

次回はこの記録のコミット ID ではなく、その時点の新しい最適化コミットを使う。
