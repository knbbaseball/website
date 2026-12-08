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

画像の圧縮をコミットしても、過去のコミットに含まれる原本は Git に残る。現在の画像容量と Git オブジェクトの容量を分けて評価する。

```sh
git count-objects -vH
du -sh .git
```

履歴の書き換えは通常の定期圧縮とは分離し、必要になった時だけ実施する。CMS の投稿者に作業を求めない。現在のサイトを維持したまま、最適化前の大きな JPEG が占める Git オブジェクト容量を減らす。

### 対象と制約

`bin/compact-git-history` は、明示的に指定した画像最適化コミット（親が一つで、変更が `site/content/img/` の JPEG のみ）から、置換前後の blob ID を抽出する。ファイル名だけで過去の画像を置き換えたり、容量だけで削除したりしない。同じパスに以前あった別の写真はそのまま残る。対象ディレクトリ内で同一の原本 blob が使われていた箇所を置換する。対象外のパスにある同一 blob は維持するため、容量が減らない場合もある。

- 現在の `main` のツリーを完全に維持する（ツリー ID が一致しなければ失敗）。
- `main` から到達可能なコミットのみ対象にする。他のブランチ、タグ、ノート、PR の ref は書き換えない。
- 置換先は元より小さく 500 KiB 以下で、`main` から到達できる必要がある。画像最適化コミットの正当性は担当者が事前に確認する（画像の内容を自動で比較する機能はない）。
- 以前のコミット ID、署名、コミット ID を含むリンクなどは維持されない場合がある。コミット数と最新ツリーを検証するが、過去の全ツリーの同一性は目的ではない。
- Git の `fast-export --no-data` / `fast-import` を利用する。追加の `git-filter-repo` は不要。Git 2.47 系と Python 3（3.8 以上）が必要。ソースは完全な通常のクローンを使う。
- 実行対象は新規の隔離クローン。元のリポジトリ、バックアップ、GitHub は書き換えない。自動 push はしない。

### 1. 事前確認と分析（Phase 3）

画像最適化の PR を `main` にマージし、Netlify と CMS の動作を確認する。履歴整理のツール自体も通常の PR で管理する。画像だけの最適化コミット ID は手元に残しておく。例えば初回のコミットは `965e457f`。squash merge の場合でも元コミットがローカルに存在し、すべての最適化済みパスが現在の `main` と一致していれば使用できる。元コミットが失われた場合は無理に別のコミットを指定しない。

```sh
git switch main
git pull --ff-only
git log --oneline --all --grep='optimize existing website images'
bin/compact-git-history --commit 965e457f --dry-run
```

分析結果の blob 容量は非圧縮の論理容量であり、Git pack の削減量とは異なる。まだクローンも書き換えも行わない。

### 2. 独立したバックアップの作成

CMS の投稿を停止する時間帯を設ける。最新の `main` とリモートの ref 一覧を記録し、非公開の保存領域を用意する。以下は Bash で実行する例。十分な空き容量（元リポジトリに加えて複数 GiB のバックアップ・隔離クローン・一時ファイル用）を確認する。

```bash
umask 077
mkdir -p "$HOME/knb-private-backups"
stamp=$(date +%Y%m%d-%H%M%S)
backup="$HOME/knb-private-backups/website-$stamp.git"
output="$HOME/knb-private-backups/website-compact-$stamp"
remote=$(git remote get-url origin)
git fetch origin
git merge --ff-only origin/main
git ls-remote --refs origin > "$HOME/knb-private-backups/refs-$stamp.txt"
git clone --mirror --no-local "$remote" "$backup"
git -C "$backup" fsck --full --no-dangling
git -C "$backup" for-each-ref --format='%(objectname)%09%(refname)'
```

リモートの ref 一覧とバックアップを照合する。原本写真のバックアップとは別に、Git 履歴のバックアップも保管する。バックアップは公開しない。ツールはバックアップの `main` がソースの `main` と一致すること、独立した bare リポジトリであること、到達可能オブジェクトの接続性を検証するが、全リモート ref の照合は担当者が行う。

### 3. 隔離クローンの作成と検証

```bash
bin/compact-git-history --commit 965e457f --apply \
  --backup "$backup" --output "$output"
```

`--output` は存在しないディレクトリを指定する。処理前後の pack 容量、置換件数、残存 blob 数、最新ツリー ID とコミット数を表示する。隔離クローンでは古い reflog を削除し、到達不能オブジェクトを GC する。失敗時に残った出力は未検証扱いとし、再実行では別のディレクトリを指定する。元リポジトリでは GC や ref の削除を実行しない。

```bash
git -C "$output" fsck --full --no-dangling
git -C "$output" count-objects -vH
git -C "$output" status --short
git -C "$output" rev-parse 'main^{tree}'
git rev-parse 'main^{tree}'
(cd "$output" && hugo -s site --destination "$(mktemp -d)")
```

ツリー ID が一致することを確認し、Hugo ビルド、ブラウザーでの表示を確認する。Netlify が Git 履歴を使う設定の場合は生成結果の差も確認する。ここまでが Phase 3 であり、公開リポジトリの履歴は変更しない。

### 4. 公開リポジトリの更新（Phase 4・別工程）

公開の前に CMS 投稿を止め、リモートの `main` がバックアップ時の ID から動いていないこと、他ブランチ・タグ・PR の扱い、GitHub の保護設定、Netlify の再デプロイ手順を確認する。古い ref が原本 blob を参照している場合、GitHub 上の容量は減らないことがある。全 ref の一括 force push や削除は行わない。公開時は対象を `main` に限定し、記録した旧 ID を明示した lease を使う手順を Phase 4 で別途決める。

更新後は Netlify と CMS の投稿を確認し、古いローカルクローンは再取得する。GitHub 上の古いオブジェクトが直ちに削除される保証はない。履歴書き換えは EXIF や個人情報を完全に消去する手段ではない。第三者のクローン、フォーク、キャッシュやバックアップに古い画像が残り得る。

### テスト

```sh
bash tests/compact-git-history.sh
```

一時的な Git リポジトリと合成画像を使う。実サイトの画像、元の Git 履歴、リモートには触れない。
