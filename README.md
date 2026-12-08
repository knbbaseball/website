[![Netlify Status](https://api.netlify.com/api/v1/badges/af898644-fcad-4d2d-90d1-4a3bb81205bd/deploy-status)](https://app.netlify.com/sites/knbbaseball/deploys)

## Quick start

Install [just](https://just.systems/) and the Hugo version in `.tool-versions`.

```sh
just --list
just bootstrap
just setup
just server
```

## Maintenance

```sh
just image-audit
just test
```

- [画像ファイルと Git リポジトリの定期メンテナンス](docs/maintenance.md) — 現行の手順書
- [ADR](docs/adr/README.md) — 設計・運用上の判断と背景
- [作業記録](docs/worklog/README.md) — 実施内容、検証結果、経緯

Local scripts live in `tools/`. The `justfile` is the usual entry point.
History publication remains a separate manual operation; no recipe force-pushes.
Netlify continues to build the site directly with Hugo.
