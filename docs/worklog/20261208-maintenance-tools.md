# 2026-12-08: 保守コマンドと文書の整理

## 目的

初回の画像最適化・履歴整理を一度きりの作業にせず、次回も迷わず実行できるようにする。現行手順、設計判断、過去の実績を分離する。

## 変更

- `bin/` の全 7 スクリプトを `tools/` に移動し、内部参照・テストの fixture も更新。
- `justfile` に開発、ビルド、テスト、画像調査、画像圧縮、履歴整理の plan / pre / compact / post / audit レシピを追加。既定は一覧表示のみ。
- `docs/maintenance.md` を現行のレシピに合わせ、初回の記録を worklog に分離。
- ADR 0001〜0003 と worklog の目次を作成。
- 公開、force-push、ブランチ削除は引き続き手動。サイトのコンテンツ、Netlify と CMS の設定、画像処理のアルゴリズムは変更しない。

## 検証

公開済み `7e2065c217e36feaccdf59d78f43056b33e3cc98` の変更対象 13 ファイルについて Git blob ID が一致することを確認した。パッチ作成環境では Hugo と just が利用できないため、Bash / sh / Python の構文検査と 4 回帰テストスイートの直接実行はすべて成功した。実機では `just --list`、`just test`、`just build` を実行する。just の引数の受け渡しは公式マニュアルの positional-arguments に従う。実機での結果は後から追記する。

関連: [ADR 0003](../adr/0003-just-and-tools.md)、[初回作業記録](20261208-image-optimization.md)、[現行手順](../maintenance.md)。
