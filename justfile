# 手元での開発と保守。履歴の公開は手動で行う。
set positional-arguments
set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

export PATH := env("PATH") + ":" + env("HOME") + "/.local/share/mise/shims"

# 利用できるコマンドを表示する。
@default:
    just --list

# 開発に必要なツールを確認する。
bootstrap:
    tools/bootstrap

# 手元の開発環境を準備する。
setup: bootstrap
    tools/setup

# 手元でウェブサイトを表示する。
server:
    tools/server server

# サイトとローカル編集用の Decap サーバーを起動する。
admin:
    tools/server admin

# 手元のサイトを起動し、ブラウザーで開く。
open-site:
    tools/server open-site

# 手元の管理画面を起動し、ブラウザーで開く。
open-admin:
    tools/server open-admin

# Hugo でウェブサイトを生成する。
build:
    hugo -s site

# すべてのテストを実行し、失敗したら中止する。
test:
    bash tests/site.sh
    bash tests/optimize-images.sh
    bash tests/compact-git-history.sh
    bash tests/verify-compact-git-history.sh
    bash tests/audit-compact-git-history.sh

# Git 管理下の JPEG を調査する（画像は変更しない）。
image-audit:
    tools/optimize-images --dry-run

# 原本を指定先に保存し、画像を最適化する。
image-optimize backup:
    tools/optimize-images --apply --backup-dir "$1"

# 画像専用の最適化コミットを調査する（履歴は変更しない）。
history-plan commit:
    tools/compact-git-history --commit "$1" --dry-run

# 履歴整理の前にバックアップと作業条件を確認する。
history-pre backup output commit:
    tools/verify-compact-git-history pre "$@"

# 隔離したコピーで履歴を整理する（公開はしない）。
history-compact commit backup output:
    tools/compact-git-history --commit "$1" --apply --backup "$2" --output "$3"

# 整理後のコピーと本番設定での Hugo ビルドを検証する。
history-post backup output:
    tools/verify-compact-git-history post "$@"

# 残っている元画像とリモートのブランチ・タグを調査する。
history-audit backup output commit:
    tools/audit-compact-git-history "$@"

# 残っている元画像と過去の保存場所をすべて表示する。
history-audit-details backup output commit:
    tools/audit-compact-git-history "$@" --details

# GitHub のルールと PR も確認する（認証済みの gh が必要）。
history-audit-github backup output commit:
    tools/audit-compact-git-history "$@" --github
