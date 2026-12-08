#!/usr/bin/env bash
set -euo pipefail
script=$(cd "$(dirname "$0")/../tools" && pwd)/audit-compact-git-history
compact=$(cd "$(dirname "$0")/../tools" && pwd)/compact-git-history
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
repo=$w/source; remote=$w/remote.git; backup=$w/backup.git; out=$w/out
export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
git init -q -b main "$repo"; cd "$repo"
mkdir -p site/content/img site/content/images old other tools
cp "$compact" tools/compact-git-history; chmod +x tools/compact-git-history
for i in a b c d; do python3 -c 'import sys; print(sys.argv[1]*10000)' "$i" > "site/content/img/$i.jpg"; done
cp site/content/img/a.jpg 'old/old photo.jpg'
cp site/content/img/d.jpg 'site/content/images/legacy photo.jpg'
cp site/content/img/b.jpg 'other/other.bin'
cp site/content/img/c.jpg 'other/current.jpg'
git add .; git commit -qm initial
git branch side
rm -r old site/content/images; rm other/other.bin; git add -A; git commit -qm 'remove historical paths'
git switch -q side; echo side > side.txt; git add .; git commit -qm side
git switch -q main; git merge -q --no-ff side -m merge
for i in a b c d; do echo "$i" > "site/content/img/$i.jpg"; done
git add site/content/img; git commit -qm optimize; opt=$(git rev-parse HEAD)
git init -q --bare -b main "$remote"; git remote add origin "$remote"; git push -q -u origin main side
git tag -a test-tag -m tag HEAD~1; git push -q origin test-tag
git clone -q --mirror --no-local "$remote" "$backup"
tools/compact-git-history --commit "$opt" --apply --backup "$backup" --output "$out" >/dev/null
bash "$script" "$backup" "$out" "$opt" --details | tee "$w/report"
grep -q 'selected originals: 4; surviving: 3' "$w/report"
grep -q 'ONLY HISTORICAL JPEG PATHS OUTSIDE SCOPE: 1' "$w/report"
grep -q 'OTHER HISTORICAL PATHS - review manually: 1' "$w/report"
grep -q 'USED AT TIP - must retain: 1' "$w/report"
grep -q 'old/old photo.jpg' "$w/report"
if grep -q 'legacy photo.jpg' "$w/report"; then echo 'FAIL: retained supported historical path'; exit 1; fi
grep -q 'refs/heads/side' "$w/report"
grep -q 'refs/tags/test-tag' "$w/report"
grep -q 'AUDIT COMPLETE' "$w/report"
git -C "$remote" update-ref refs/heads/extra "$(git rev-parse HEAD)"
if bash "$script" "$backup" "$out" "$opt"; then echo 'FAIL: accepted changed remote'; exit 1; fi
git -C "$remote" update-ref -d refs/heads/extra
echo changed > "$out/dirty.txt"
if bash "$script" "$backup" "$out" "$opt"; then echo 'FAIL: accepted dirty output'; exit 1; fi
echo 'PASS: historical paths, out-of-scope categories, tip protection, merge history, branch/tag inventory, changed remote and dirty output guards'
