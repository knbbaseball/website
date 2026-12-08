#!/usr/bin/env bash
set -euo pipefail
script=$(cd "$(dirname "${BASH_SOURCE[0]}")/../tools" && pwd)/optimize-images
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if command -v magick >/dev/null; then im=(magick); identify=(magick identify); else im=(convert); identify=(identify); fi
cd "$work"
mkdir -p repo/tools repo/site/content/img
cd repo
git init -q; git config user.name Test; git config user.email test@example.invalid
cp "$script" tools/
photo='site/content/img/large photo.jpg'
small=site/content/img/small.jpg
png=site/content/img/graphic.png
"${im[@]}" -seed 42 -size 2500x1700 plasma:fractal -quality 98 "$photo"
"${im[@]}" -size 80x60 xc:blue "$small"
"${im[@]}" -size 100x60 xc:none "$png"
git add .; git commit -qm fixtures
old=$(git hash-object "$photo"); small_hash=$(git hash-object "$small"); png_hash=$(git hash-object "$png")
tools/optimize-images > "$work/dry.log"
grep -q 'candidates: 1; changed: 0' "$work/dry.log"
[[ -z $(git status --porcelain) ]]
if tools/optimize-images --apply >/dev/null 2>&1; then exit 1; fi
if tools/optimize-images --apply --backup-dir "$PWD/backup" >/dev/null 2>&1; then exit 1; fi
touch dirty
if tools/optimize-images --apply --backup-dir "$work/dirty-backup" >/dev/null 2>&1; then exit 1; fi
rm dirty
tools/optimize-images --apply --backup-dir "$work/backup" | tee "$work/apply.log"
grep -q 'candidates: 1; changed: 1; issues: 0' "$work/apply.log"
[[ $(git hash-object "$work/backup/$photo") == "$old" ]]
[[ $(git hash-object "$small") == "$small_hash" ]]
[[ $(git hash-object "$png") == "$png_hash" ]]
[[ $(git hash-object "$photo") != "$old" ]]
[[ $(wc -c < "$photo") -le 512000 ]]
[[ $("${identify[@]}" -format '%w' "$photo") -le 1920 ]]
git add .; git commit -qm optimized
tools/optimize-images --apply --backup-dir "$work/backup2" > "$work/again.log"
grep -q 'candidates: 0; changed: 0' "$work/again.log"
[[ -z $(git status --porcelain) ]]
printf 'PASS: audit, backup, compression, path preservation, PNG/small JPEG preservation, clean checkout guard and repeat run\n'
