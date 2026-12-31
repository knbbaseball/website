# ウェブサイトの仕組み（基本設計）

このサイトでは、投稿担当者がブラウザー上の管理画面で記事や写真を編集します。GitHub に保存された内容から Hugo が公開用ファイルを生成し、Netlify が公開します。

- [公開サイト](https://knbbaseball.netlify.app/)
- [管理画面](https://knbbaseball.netlify.app/admin/)
- [GitHub リポジトリ](https://github.com/knbbaseball/website)

日々の更新は[投稿担当者の手引き](editor-guide.md)、アカウント管理と障害対応は[管理者の手引き](cms-guide.md)、画面とコードの対応や復旧手順は[開発者の手引き](developer-guide.md)を参照してください。

## 全体の流れ

```mermaid
flowchart TD
  E[投稿担当者のブラウザー] --> C[Decap CMS]
  C <-->|本人確認・ログイン| I[Netlify Identity]
  C <-->|記事や写真の読み書き| G[Git Gateway]
  G <--> R[GitHub: main ブランチ]
  R --> N[Netlify]
  N --> H[Hugo: HTML などを生成]
  H --> P[公開サイト]
  P --> V[一般閲覧者]
```

## それぞれの役割

| 名前 | 役割 |
| --- | --- |
| Decap CMS | 記事や写真を編集するブラウザー上のアプリ |
| Netlify Identity | 投稿担当者の本人確認・ログイン |
| Git Gateway | 認証された CMS から GitHub へのアクセスを仲介 |
| GitHub | 記事・写真・プログラムと変更履歴を保管 |
| Git | ファイルの変更履歴を記録する仕組み |
| Hugo | 記事や写真から公開用 HTML などを生成 |
| Netlify | Hugo の実行と生成ファイルの公開 |
| unpkg | Decap CMS のプログラムを配信する外部サービス |

## 管理画面を開くとき

1. ブラウザーが Netlify から `/admin/` の HTML を取得します。
2. HTML が Netlify Identity のウィジェットと Decap CMS の JavaScript を読み込みます。
3. Decap CMS が `/admin/config.yml` を読み、編集画面を組み立てます。
4. Netlify Identity でログインし、本人確認を行います。
5. Git Gateway を通じて GitHub の記事などを読み書きします。

管理画面の HTML が表示されること、ログインできること、記事を保存できることは別々の段階です。公開サイトが表示できても、管理画面や認証サービスに問題が起きることがあります。

## 記事を公開するとき

1. 投稿担当者が CMS で記事や写真を編集します。
2. 保存すると Git Gateway 経由で GitHub の `main` に変更が記録されます。変更記録を「コミット」と呼びます。
3. Netlify が変更を検知し、Hugo を実行します。
4. Hugo が公開用ファイルを生成し、Netlify がデプロイ（公開環境への反映）します。
5. 一般閲覧者が更新されたページを見られるようになります。

GitHub への保存に成功しても、Hugo のビルドや Netlify のデプロイが失敗すると公開サイトには反映されません。デプロイが `Canceled` と表示されても、変更内容によりビルドが省略された可能性があるため、ログで理由を確認します。

## 静的ウェブサイトとは

このサイトは、閲覧者がアクセスするたびにデータベースからページを組み立てるのではなく、Hugo があらかじめ生成した HTML や画像を配信します。この方式を「静的ウェブサイト」と呼びます。管理画面や認証に問題が起きても、公開済みページは閲覧できる場合があります。

## 主なファイル

| ファイル・ディレクトリ | 内容 |
| --- | --- |
| `site/static/admin/index.html` | 管理画面の入口。Identity と Decap CMS を読み込む |
| `site/static/admin/config.yml` | CMS の接続先、編集対象、画像保存先など |
| `site/config.yaml` | Hugo のサイト設定 |
| `netlify.toml` | Netlify のビルド設定 |
| `site/content/blog/` | 記事 |
| `site/content/team/` | チーム情報 |
| `site/content/img/` | 投稿された写真 |
| `site/layouts/` | ページのテンプレート |

Netlify Identity の登録ユーザーや Git Gateway の接続状態は Netlify 側で管理されます。GitHub の設定ファイルだけでは、実際のユーザーや権限は分かりません。

## 写真と公開情報

CMS でアップロードした写真は `site/content/img/` に保存され、サイトでは `/img/` として参照されます。Hugo が表示用画像を生成しても、GitHub に保存される原本の容量が自動的に小さくなるわけではありません。画像の整理は [保守手順書](maintenance.md) に従います。

このリポジトリは公開されているため、記事や写真の原本・変更履歴も公開され得ます。公開許可のない写真、個人情報、パスワードや秘密情報を保存しないでください。

## 参考資料

- [Decap CMS 公式文書](https://decapcms.org/docs/)
- [Netlify 公式文書](https://docs.netlify.com/)
- [Hugo 公式文書](https://gohugo.io/documentation/)
