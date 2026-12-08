[![Netlify Status](https://api.netlify.com/api/v1/badges/af898644-fcad-4d2d-90d1-4a3bb81205bd/deploy-status)](https://app.netlify.com/sites/knbbaseball/deploys)

## 🚀 Quick start

```bash
bin/bootstrap
bin/setup
bin/server
```

## Maintenance

- [画像ファイルと Git リポジトリの定期メンテナンス](docs/maintenance.md)

```bash
bin/optimize-images --dry-run
```

For occasional Git history maintenance, see the same guide before using
`bin/compact-git-history --commit <image-optimization-commit> --dry-run`.
The utility never pushes rewritten history.
