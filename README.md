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

For occasional Git history maintenance, use the workflow in the guide:

- `bin/compact-git-history` — prepare an isolated rewrite (dry-run by default).
- `bin/verify-compact-git-history` — pre/post checks.
- `bin/audit-compact-git-history` — inspect remaining original blobs and remote refs.

These tools never publish rewritten history. Publication is a separate manual step.
