# 上郷ノーティボーイズのウェブサイト

[![Netlify Status](https://api.netlify.com/api/v1/badges/af898644-fcad-4d2d-90d1-4a3bb81205bd/deploy-status)](https://app.netlify.com/sites/knbbaseball/deploys)

記事や写真は Decap CMS から投稿し、Hugo で生成したサイトを Netlify で公開しています。

## 目的から手引きを選ぶ

[運営ガイドの目次](docs/README.md)から、更新したい内容や困っている症状に合わせて手順を探せます。

| やりたいこと | 読むもの |
| --- | --- |
| 記事を書く、予定表やチーム情報を直す | [投稿担当者の手引き](docs/editor-guide.md) |
| アカウントを引き継ぐ、投稿や公開の問題を調べる | [管理者の手引き](docs/cms-guide.md) |
| 投稿から公開までの全体像を図で見る | [ウェブサイトの仕組み](docs/architecture.md) |
| コードを変更する、動作を確認する、元に戻す | [開発者の手引き](docs/developer-guide.md) |

## 手元で確認する

[just](https://just.systems/)、Bash 4.3 以上、curl、[指定版](.tool-versions)の Hugo Extended を用意し、この README があるフォルダーで実行します。

```sh
just setup
just open-site
```

| コマンド | できること |
| --- | --- |
| `just server` / `just open-site` | [手元のサイト](http://localhost:1314/)を起動。後者はブラウザーも開く |
| `just admin` / `just open-admin` | サイトと[手元の管理画面](http://localhost:1314/admin/)を起動。後者は管理画面を開く |
| `just build` | 公開用ファイルを手元の `site/public/` に生成する |
| `just test` | サイトの生成と保守ツールをテストする |

管理画面の編集に限り Node.js 20 以上と npm を使います。初回は npx が Decap のサーバーを取得します。**手元の管理画面で保存すると作業中のファイルが変わります。** [保存先と写真の扱い](docs/developer-guide.md#手元で管理画面を試す)を先に確認してください。

起動した端末を開いたままにし、終了時に Ctrl+C を押します。すでに起動していたサーバーはそのまま残ります。コマンド一覧は `just` で確認できます。

## 保守資料

- [保守手順書](docs/maintenance.md)：写真や Git 履歴の整理方法
- [設計・運用の判断](docs/adr/README.md)：採用した方法とその理由
- [作業記録](docs/worklog/README.md)：過去の作業内容と確認結果
