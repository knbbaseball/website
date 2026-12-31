# 開発者の手引き ── 久しぶりにサイトを直すときに

**すでに不具合が出ている場合**は、[原因の切り分け](#原因の切り分け)から始めてください。変更を始める前なら、まず手元で今のサイトを表示し、直したいページの URL と現在の見え方を控えます。

[全体図と用語](architecture.md) ｜ [投稿画面の項目](editor-guide.md) ｜ [管理者の対応](cms-guide.md) ｜ [写真と履歴の保守](maintenance.md)

## 一つのサイトに二つの編集経路

投稿担当者が管理画面で直した原稿も、開発者が手元で直したプログラムも、最後は同じ GitHub の `main` に集まります。`main` は公開の元になる変更履歴です。開発中にも投稿によって先に進みます。

```mermaid
flowchart TD
  A["投稿担当者が /admin/ を開く"] --> B["Decap CMS で入力"]
  I["Netlify Identity が本人を確認"] --> B
  B --> C["Git Gateway が書き込みを仲介"]
  C --> M["GitHub の main に保存"]
  D["開発者が手元で編集"] --> L["手元の Hugo で表示確認"]
  L --> R["作業ブランチの変更を確認して取り込む"]
  R --> M
  M --> N["Netlify が site で Hugo を実行"]
  N --> P["site/public に HTML・画像・CSS・JS ができる"]
  P --> W["Netlify が公開"]
  W --> V["閲覧者のブラウザー"]
  W --> A
```

Hugo は原稿とひな形からページを作る道具です。この作業を「ビルド」、できたファイルを配信先に反映する作業を「デプロイ」と呼びます。閲覧のたびに Hugo が動くわけではありません。ログインが止まっていても、作成済みの記事を読めるのはこのためです。

**「保存できた」「ページを生成できた」「読者に見えた」を一つずつ確かめます。** 確認先は順に [GitHub の履歴](https://github.com/knbbaseball/website/commits/main/)、[Netlify の公開履歴](https://app.netlify.com/sites/knbbaseball/deploys)、[公開サイト](https://knbbaseball.netlify.app/)です。

## ファイルの地図

```text
リポジトリの先頭
├─ .tool-versions       手元で使う Hugo Extended の版
├─ justfile             よく使うコマンドの一覧
├─ netlify.toml         公開時の作業場所・コマンド・出力先
├─ tools/ と tests/     開発と保守の道具・そのテスト
├─ docs/                説明書・設計判断・作業記録
└─ site/                Hugo が読む範囲
   ├─ config.yaml       サイト名、メニュー、記事件数など
   ├─ content/          原稿と投稿写真
   ├─ layouts/          HTML のひな形（テンプレート）
   │  └─ partials/      表やメニューなどの部品
   ├─ assets/           加工して使う CSS と JavaScript
   ├─ static/           そのまま配る管理画面やロゴ
   ├─ resources/_gen/   加工結果の再利用に使うファイル
   └─ public/           ビルドでできる公開用ファイル
```

例えば `site/public/index.html` を直接直しても、次の生成で上書きされます。表示された言葉を変えるならまず `content/`、並び方や HTML を変えるなら `layouts/`、色や余白なら `assets/css/main.css` を探します。以下では特記しない限り `site/` からの相対パスです。

## ホーム画面を上から読む

[共通の枠](../site/layouts/_default/baseof.html)の `block "main"` に[ホーム専用のひな形](../site/layouts/home.html)の `define "main"` が入ります。`partial` は、別ファイルに書いた部品をその場所に差し込む命令です。

```text
画面の上から下へ                表示を担当するファイル・原稿の項目
──────────────────────────────────────────────────────────
ロゴ・サイト名・メニュー         partials/site-header.html
──────────────────────────────────────────────────────────
大きな写真                       image → partials/progressive-image.html
代表挨拶・顔写真・氏名           blurb → text / gmImage / gmName
横に流れる案内                   banner
予定表                           schedule → partials/schedule-table.html
お知らせ・リンク                 info → title / content / image / actionText / actionUrl
自由に書ける本文                 .Content
最新記事                         partials/blog-table-recent.html
全記事へのリンク・タグ           home.html と partials/site-tags.html
──────────────────────────────────────────────────────────
ロゴ・著作権・ソースへのリンク   partials/site-footer.html
```

中央の写真から本文までは[ホームの原稿](../site/content/_index.md)から来ます。最新記事とタグは別の原稿を集めて作ります。ヘッダーとフッターはほかのページでも使うため、ここを直したら記事の詳細画面でも確認します。

### 実例：予定表の「場所」がリンクになるまで

1. [管理画面の設定](../site/static/admin/config.yml)で「ページ」→「ホーム」の保存先が `site/content/_index.md` と決まります。`label` は人が読む欄の名前、`name` は保存する項目名、`widget` は入力方法です。`list` は繰り返し、`object` は関連する項目のまとまりです。
2. 原稿の冒頭の `---` で囲んだ部分に項目が入ります。これをフロントマターと呼びます。次はその一部を抜き出した架空の例です。YAML では行頭の空白が階層を表し、先頭の `-` が予定1件の始まりです。

```yaml
schedule:
  - team: A
    date: 2027-04-04
    time: "9:00〜12:00"
    description: 午前練習
    location_text: 第1グラウンド
    location_url: "https://example.org/map"
```

3. `home.html` が `.Params.schedule` を[予定表の部品](../site/layouts/partials/schedule-table.html)に渡します。`.` は今扱っているものです。ここではページ全体から予定のリストに変わり、さらに `range` の内側では予定1件になります。
4. `range` は入力順に1行ずつ出力します。日付は `date_no_year.html` が「4/4(日)」に整えます。古い行を隠す条件や並べ替えはありません。
5. 場所URLの前後の空白を除き、値が残れば場所をリンクにします。未入力や全角スペースだけの場合は文字だけです。

![架空の予定を使った表示確認。1行目は場所URLなし、2行目はあり](images/schedule.png)

確認するときは、A の場所が文字だけで、B の場所だけがリンクになることを見ます。開発者ツールで場所のセルを選び、B にだけ `<a>` があるかを調べると、色の問題とリンク生成の問題を区別できます。

**変更範囲の見分け方**　列の見出し「場所」を「会場」にするだけなら表の `<th>` を直します。入力画面の表示名も変えるなら `label` を直します。`name` まで変えると古い原稿に入っている `location_text` と一致しなくなります。新しい欄を増やすときは古い原稿にその欄がない場合も試します。

### 原稿の本文はどこに入る？

[リンク集の原稿](../site/content/links.md)が短い実例です。最初の囲みの中の `title` は見出しに使われ、二つ目の `---` より下が本文です。管理画面の `body` はここに保存されます。Hugo が Markdown の箇条書きやリンクを HTML に変え、ひな形の `.Content` に入れます。設定で本文中の生の HTML も許可しているため、出所の分からない埋め込みコードを貼らないでください。

## ページ別の早見表

| 開く場所 | 元のデータ | `layouts/` 内で読む場所 |
| --- | --- | --- |
| `/` | `content/_index.md` | `home.html` |
| `/blog/` | `content/blog/_index.md` と各記事 | `blog/section.html` → `partials/blog-table-all.html` |
| 記事を1件開く | `content/blog/` の個別の .md | `blog/single.html` → 日付・タグ・写真・本文 |
| `/team/` | `content/team/` の各期 | `_default/section.html` → 公開日の新しい順に概要を表示 |
| 各期のページ | 各期の .md | `team/single.html` → `partials/players.html`、`coaches.html`、`scores.html` |
| `/links/` | `content/links.md` | `_default/single.html` |
| `/tags/` と各タグ | 記事やチームの `tags` | `_default/terms.html`、`_default/taxonomy.html`。一覧へのリンクは `partials/site-tags.html`、記事内は `partials/page-tags.html` |
| 見つからないページ | 戻り先のリンクと案内文 | `404.html` |
| `/admin/` | `static/admin/index.html` と `config.yml` | 管理画面専用の HTML と外部プログラムを使用 |

- **記事数**　[サイト設定](../site/config.yaml)の `params.mainSections` は `blog`、`recentPostCount` は6です。ホームは先頭6件、記事一覧は全件を表にします。`pagination.pagerSize` の30を変えてもこの表は分割されません。ホームの「全記事」の件数と二つの表は、同じ `partials/blog-pages.html` で表示対象を選びます。
- **記事のアドレス**　新規記事のファイル名は年月日と時分を使う設定です。題目から推測せず、一覧のリンク先を確認します。日付のずれは原稿の時刻と時差、CMS の `picker_utc`、Hugo の `Asia/Tokyo` を見比べます。
- **期のアドレス**　`slug` は URL に使う文字列です。例えば確認時点で `content/team/38ki.md` は `slug: 37ki` で、生成先は `/team/37ki/` です。ファイル名だけを頼りに一括変更するとリンク切れの原因になります。
- **チームの表**　`players`、`coaches`、`scores` は値があるときだけ該当する見出しと表が出ます。試合結果の `score` と `win` はそれぞれ別の入力値です。

## 写真が表示されるまで

管理画面の `media_folder` が保存先、`public_folder` が原稿に書くパスです。`content/img/index.md` の `headless: true` は、このフォルダーを写真の置き場として扱い、独立した紹介ページを作らない指定です。

```mermaid
flowchart TD
  A["投稿した写真 → site/content/img/park.jpg"] --> B["原稿の指定 /img/park.jpg"]
  B --> C{"どこに使う？"}
  C -->|ホームや記事・チームの大きな写真| D["progressive-image.html が画像を探す"]
  D -->|対応形式で原本が見つかる| E["中央を基準に 1200 × 900 に切り抜く"]
  E --> F["幅 20 px の小さな画像を先に表示"]
  F --> G["ブラウザーで大きな画像に切り替える"]
  D -->|対象外または見つからない| H["指定されたパスをそのまま使う"]
  C -->|代表写真・お知らせの写真| H
```

[画像の部品](../site/layouts/partials/progressive-image.html)は最後の拡張子を小文字にそろえて形式を判定します。`park.JPG` や `park.1.jpg` も JPEG として扱います。元のパスが間違っていれば直接表示も失敗します。

写真がぼやけたままなら、ブラウザーの開発者ツールで「Network」（通信一覧）を開き、再読み込みします。小さい画像、大きい画像、jsDelivr からの `progressive-image.js` と CSS のどこまで取得できたか確認します。端が切れる場合は中央基準の切り抜きも確認します。

Hugo の加工は表示用です。投稿した原本は Git に残ります。容量調査は `just image-audit` から始めます。原本の圧縮と過去の履歴の整理は影響範囲が異なるため、[保守手順書](maintenance.md)と[設計判断](adr/README.md)を先に読みます。

## 見た目とスマホの操作

[head.html](../site/layouts/partials/head.html) が各ページで使う CSS（色や配置）と JavaScript（操作への反応）を読み込みます。今のスタイルは [main.css](../site/assets/css/main.css) にあります。通常の開発に Bulma や Sass の準備は要りません。

```text
site-header.html  ボタンとリンクの入れ物を作る
        ↓
js/main.js        Navbar.init() を呼ぶ
        ↓
js/navbar.js      ボタンを押すと site-nav__menu--open を付け外しする
        ↓
css/main.css      幅768px以下では、この印が付いたメニューを表示する
```

![幅390pxのブラウザーで記事一覧のメニューを開いた状態](images/menu.png)

上図は幅390pxでの表示例です。オレンジの枠は説明用です。開くと三本線が「×」になり、記事一覧では「記事」に `aria-current="page"` が付きます。メニューの URL は末尾のスラッシュまでページの URL と一致させます。

ボタンを押しても開かないときは「Elements」（要素）で `aria-expanded` が `false` と `true` の間で変わるかを見ます。変わらなければ [navbar.js](../site/assets/js/navbar.js) がボタンとメニューを見つけられるか、変わるのに見えなければ CSS の指定を確認します。リンク選択と Escape キーでも閉じます。

メニューの項目と順番は `config.yaml` の `menu.main` と `weight` で決まります。上部のサイト名とロゴのパスは `site-header.html` に直接書かれています。下部は `site-footer.html` が設定の `logoImage` や `sourceCodeUrl` を読みます。名称やリポジトリの移転時は両方のリンク先を確認します。

## 管理画面と外部サービス

| 起きること | 追いかける場所 |
| --- | --- |
| 投稿画面を開く | [管理画面の入口](../site/static/admin/index.html) が unpkg から Decap CMS 3.15.1 を読み、`/admin/config.yml` で日本語の入力欄を作る |
| ログインする | Identity のスクリプトを管理画面とホームで読む。ホームの `home.html` にはログイン後に `/admin/` へ移る処理がある |
| 原稿を取得・保存する | `backend.name` は `git-gateway`、`branch` は `main`。本人確認後の読み書きは Git Gateway が仲介する |
| 写真だけを追加・削除する | CMS の `commit_messages` が `[skip ci]` を付ける。原稿を更新した記録も探す |
| 公開する | [netlify.toml](../netlify.toml) で作業場所は `site`、実行は `hugo`、公開先はそこから見た `public` |

登録ユーザー、招待状況、Git Gateway の実際の接続、Netlify 側で選択されたリポジトリや公開ブランチは管理サービスで確認します。Git のコピーだけでは復元できない情報です。障害時の確認順は[管理者の手引き](cms-guide.md)にあります。

## 手元で管理画面を試す

サイトを見るだけなら `just open-site` を使います。記事の入力や保存も試す場合は、次の順で進めます。

1. `git status -sb` で作業中の変更を確認します。試し書きはほかの編集と混ざらないよう、専用の作業ブランチで行います。
2. Node.js 20 以上と npm を用意し、`just open-admin` を実行します。初回は npx が `decap-server@3.12.1` を取得します。ブラウザーを自分で開く場合は `just admin` を使います。
3. アドレスが **http://localhost:1314/admin/** であることを確認します。「ログイン」を押して記事一覧を開きます。本番のアカウント情報は入力しません。
4. 保存後は [手元のサイト](http://localhost:1314/) で表示を確認し、`git status --short` と `git diff` で変更を確認します。新しい写真や原稿は未追跡ファイルとして表示されることがあります。
5. 作業が終わったら起動した端末で Ctrl+C を押します。保存したファイルは停止後も残ります。試し書きを公開用の変更に含めないようにします。

```text
手元の投稿画面（1314/admin/）
    ↓ 保存
Decap のローカルサーバー（8082）→ 作業中の site/content/
                                          ↓ Hugo が読み込む
                                   手元のサイト（1314）
```

手元の保存では GitHub への送信や公開は行いません。写真の原本を一度に読み込むと Decap の応答サイズの上限を超えるため、手元のメディア一覧は `site/content/img/uploads/` のみを対象にします。手元で追加した写真の参照先は `/img/uploads/` です。既存の写真は引き続きサイトに表示されます。

`tools/server` は起動時に一時フォルダーに管理画面の設定を作ります。公開用の `site/static/admin/config.yml` を変更した場合はサーバーを再起動してください。ポートが使用中と表示されたら、別のプロジェクトや古い設定のサーバーが動いていないか確認します。ほかの人のプロセスは停止しないでください。

## 安全に変更する練習

例としてホームの最新記事を6件から3件にしてみます。以下のコマンドはリポジトリの先頭で実行します。Git、just、[指定版の Hugo Extended](../.tool-versions) を使います。`just bootstrap` は Hugo の版を表示するチェックです。`just setup` は同じチェックを行い、管理画面の編集に必要な道具も案内します。

### 1. 編集前の状態を確認する

```sh
git status -sb
git fetch origin
git branch -vv
just bootstrap
```

未保存の変更や作業中のブランチがあれば、先に作業の持ち主と内容を確認します。次は作業ツリーがきれいで、ローカルの `main` に独自の変更がないときの例です。

```sh
git switch main
git pull --ff-only origin main
git switch -c try/recent-post-count
just server
```

`--ff-only` は手元の履歴をそのまま先に進められる場合にだけ更新します。失敗したら[履歴が分かれたとき](#履歴が分かれたとき)を確認します。サーバーが表示する手元の URL を開き、ホームと記事一覧の件数を見ます。停止は Ctrl+C です。

この練習では `just server` で Hugo だけを起動します。管理画面で入力を試すときは[手元で管理画面を試す](#手元で管理画面を試す)を参照してください。

### 2. 一か所だけ変えて結果を予想する

`site/config.yaml` の `recentPostCount: 6` を `recentPostCount: 3` に変えます。設定が反映されなければサーバーを再起動します。ホームの最新記事だけが3件になり、記事一覧には4件目以降も残るはずです。練習だけならエディターで6に戻し、`git diff -- site/config.yaml` で差分が消えたことを確認します。

### 3. 公開用の生成と画面の両方を確認する

```sh
git status --short
git diff --check
git diff
just build
HUGO_ENV=production HUGO_ENABLEGITINFO=true hugo -s site
```

最後の行は Netlify の本番用環境変数に合わせた生成です。手元でファイルができるだけで公開はされません。開発サーバーとは異なり、通常のビルドでは CSS と JavaScript を圧縮し、内容に応じた識別子をファイル名に付けます。Hugo を更新するときは `.tool-versions` と `netlify.toml` のバージョンを照合します。

| 変更したところ | 確認すること |
| --- | --- |
| 共通部分・CSS | ホーム、記事、チーム、リンク集で余白と文字。幅768pxと769pxでメニューの開閉と移動 |
| 予定表 | 場所URLの有無、長い説明、スマホで表の右端まで読めるか |
| 記事・タグ | 一覧から詳細、タグから該当ページ、写真のある記事とない記事 |
| チーム | 一覧から各期を開き、空の表と入力済みの表の両方を確認 |
| 画像 | 読み込み直後と完了後、切り抜き、画像の取得エラー |
| 管理画面 | 変更した設定ファイルの読み込み、既存原稿の項目。実際の保存は合意した更新で確認 |
| サイトのひな形 | `bash tests/site.sh` で架空の原稿からメニュー・記事数・場所リンク・日付・画像を確認 |
| 保守用スクリプト | `just test` で画像最適化・履歴整理のテストを実行 |

`just test` は生成した HTML と保守ツールを検査します。ブラウザー上の見た目やログインは別途確認します。ビルドが成功しても写真のリンク切れやボタンの不具合は残り得ます。

### 4. 変更を共有して公開を見届ける

実際に採用する変更だけを対象にします。次は件数変更を採用する場合の例です。

```sh
git add site/config.yaml
git diff --cached
git commit -m "ホームの最新記事を3件に変更"
git fetch origin
git diff --stat origin/main...HEAD
git push -u origin try/recent-post-count
```

最後の行で作業ブランチが GitHub に送られます。GitHub で `main` 宛てのプルリクエスト（変更の確認依頼）を作り、変更理由・確認した画面・戻し方を書きます。投稿者の更新と重なっていたら新しい原稿を残して再確認します。取り込み後は `main` のコミット番号と Netlify の公開対象を照合し、公開URLから同じ操作を試します。

## 原因の切り分け

```text
問題のページを開く
 ├─ 投稿画面だけおかしい → 管理者の手引きでログインと保存を分けて調査
 ├─ 公開ページだけ古い   → main に原稿があるか → その版が公開済みか
 └─ 手元でも再現する
     ├─ 生成できない     → 最初のエラーに出たファイル名・行番号
     ├─ 1件だけ変        → その原稿の項目名・日付・写真・slug
     ├─ 同種の全件が変   → blog/ や team/ のひな形と呼び出す部品
     └─ 全ページで変     → 共通の枠・head・CSS・JS・設定・Hugo の版
```

エラーが長いときは最初の具体的なファイル名を探します。例えば予定表から日付の部品を呼んで失敗したら、部品自体に加えて直近の予定に日付の空欄や入力ミスがないかも確認します。

```sh
git status -sb
git log -5 --oneline
git log -3 -p -- site/layouts/home.html
git grep -n 'recentPostCount' -- site/config.yaml site/layouts
```

上から順に、未記録の変更、直近の記録、特定ファイルの変更内容、設定を読むコードが分かります。ファイル名や検索語を症状に合わせて替えてください。

### 履歴が分かれたとき

```sh
git fetch origin
git rev-list --left-right --count main...origin/main
git log -5 --oneline main
git log -5 --oneline origin/main
git diff --stat main origin/main
```

左の数は手元だけ、右は GitHub だけにあるコミット数です。`0 0` なら同じ履歴です。両方が急に数千件になったら、写真の整理などで履歴を書き換えた可能性があります。番号が変わってもファイルの内容が同じことがあります。

強制プッシュや一括リセットを急がず、まず変更中のファイルを別途保全します。`git branch backup/main-before-sync main` で記録済みの履歴を残せます（同名があれば別名を使用）。この枝には未記録の編集は入りません。作業ツリーがきれいなら `git switch -c review/remote-main origin/main` で元の `main` を残してリモート版を調べられます。独自の変更を特定してから同期方法を決めます。バックアップの枝には古い写真も残るため、公開や削除は[履歴整理の手順](maintenance.md)と照らし合わせます。

## 元に戻すとき

| 状況 | 対処 |
| --- | --- |
| 手元で編集しただけ | `git diff` を見て自分の編集だけをエディターで戻す。新規ファイルは `git status` でも確認 |
| 作業ブランチだけに記録した | 取り込みを止め、その枝で修正。作業ツリーがきれいなら `git switch main` で元の表示と比較 |
| 公開済みの原稿に誤字がある | 投稿画面で該当箇所だけ訂正し、新しい投稿が消えていないか確認 |
| 公開済みのコードに不具合がある | 直前の正常版と差分を比較し、原因の変更だけを打ち消す。ほかの人の投稿を含む古い状態に一括で戻さない |

例えば、原因が通常のコミット1件に絞れた場合は、最新の `origin/main` から修正用の枝を作ります。下の `abc1234` は説明用です。実際の番号に置き換え、`git show` で対象を確認してから進みます。

```sh
git fetch origin
git switch -c fix/revert-site-change origin/main
git show --stat abc1234
```

対象に残したい変更が混ざっていないことを確認します。複数の枝をまとめたマージコミットの場合はこの例を使わず、必要な箇所だけ修正します。

```sh
git revert abc1234
git diff origin/main...HEAD
just build
```

`git revert` は古い履歴を残したまま逆の変更を記録します。競合して判断できない場合は、処理中なら `git revert --abort` で中断できます。表示を確認してから修正用の枝を共有し、通常と同じ手順で公開します。配信中の版だけを一時的に戻した場合も、`main` が壊れたままだと次の投稿で再発します。

復旧後は元の症状が消えたこと、直近の投稿が残っていること、管理画面が開くことを確認します。原因・修正・確認した版・再発防止策は[作業記録](worklog/README.md)に残してください。個人情報や認証情報は記載しません。
