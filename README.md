# 上郷ノーティボーイズのウェブサイト

[![Netlify Status](https://api.netlify.com/api/v1/badges/af898644-fcad-4d2d-90d1-4a3bb81205bd/deploy-status)](https://app.netlify.com/sites/knbbaseball/deploys)

記事や写真は Decap CMS から投稿し、Hugo で生成したサイトを Netlify で公開しています。

## 手元で確認する

[just](https://just.systems/) と `.tool-versions` に記載されたバージョンの Hugo Extended をインストールし、次のコマンドを実行します。

```sh
just server
```

利用できるコマンドは `just` で確認できます。サイトの生成には `just build`、保守ツールのテストには `just test` を使います。

## 保守資料

- [保守手順書](docs/maintenance.md)：写真や Git 履歴の整理方法
- [設計・運用の判断](docs/adr/README.md)：採用した方法とその理由
- [作業記録](docs/worklog/README.md)：過去の作業内容と確認結果
