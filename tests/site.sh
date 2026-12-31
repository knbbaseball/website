#!/usr/bin/env bash
# 実際のひな形と架空の原稿で公開用 HTML を検査する。
set -euo pipefail
cd "$(dirname "$0")/.."
bash -n tools/server
sh -n tools/bootstrap
sh -n tools/setup
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R site/{layouts,assets,static,config.yaml} "$work/"
mkdir -p "$work/content/"{blog,team,img/uploads}
cp site/content/img/index.md "$work/content/img/"
# 既存の JPEG を別名で読み込ませる。原本は変更しない。
photos=(site/content/img/*.jpg)
cp "${photos[0]}" "$work/content/img/park.JPG"
cp "${photos[0]}" "$work/content/img/uploads/park.1.jpg"
cat > "$work/content/_index.md" <<'PAGE'
---
title: ホーム
image: /img/park.JPG
schedule:
  - date: 2025-04-01
    location_text: 会場A
    location_url: "　 "
  - date: 2025-04-02
    location_text: 会場B
    location_url: " https://example.org/map "
  - date: 2025-04-03
    location_text: 会場C
---
PAGE
cat > "$work/content/blog/game.md" <<'PAGE'
---
title: 練習試合
date: 2025-04-01
image: /img/uploads/park.1.jpg
---
PAGE
printf '%s\n' '---' 'title: チーム' '---' > "$work/content/team/sample.md"
hugo -s "$work" --quiet
cd "$work/public"
check() {
    grep -Fq "$2" "$1" || { echo "$1 に $2 がありません" >&2; exit 1; }
}
check admin/index.html 'decap-cms@'
cmp admin/config.yml "$OLDPWD/site/static/admin/config.yml"
check admin/config.yml 'name: git-gateway'
check blog/index.html 'href="/blog/" class="site-nav__link site-nav__link--current" aria-current="page"'
check blog/game/index.html 'alt="練習試合"'
check index.html '全記事<sub>1</sub>'
check index.html '<a href="https://example.org/map">会場B</a>'
if sed -n '/id="schedule"/,/<\/table>/p' index.html | grep -E '<a .*会場[AC]'; then
    echo '地図のない場所にリンクがあります' >&2
    exit 1
fi
for page in index.html blog/index.html blog/game/index.html; do
    check "$page" '<time datetime="2025-04-01">2025'
done
for page in index.html blog/game/index.html; do
    check "$page" '<a class="progressive replace"'
done
echo 'メニュー・記事数・場所リンク・日付・画像の確認が完了しました'
