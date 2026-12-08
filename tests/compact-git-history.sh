#!/usr/bin/env bash
set -euo pipefail
script=$(cd "$(dirname "$0")/../tools" && pwd)/compact-git-history
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
repo=$work/source
backup=$work/backup.git
out=$work/rewritten
git init -q -b main "$repo"
cd "$repo"
git config user.name Test
git config user.email test@example.invalid
mkdir -p tools site/content/img other
cp "$script" tools/
if command -v magick >/dev/null; then im=(magick); else im=(convert); fi
photo='site/content/img/写真 space.jpg'
"${im[@]}" -size 1000x800 xc:gray +noise Random -quality 98 "$photo"
cp "$photo" other/untouched.jpg
"${im[@]}" -size 50x50 xc:red site/content/img/older.jpg
git add .; git commit -qm 'initial image'
old=$(git rev-parse "HEAD:$photo")
# A completely different earlier photograph at the same path must survive.
cp site/content/img/older.jpg "$photo"
git add .; git commit -qm 'different photo'
different=$(git rev-parse "HEAD:$photo")
cp other/untouched.jpg "$photo"
git add .; git commit -qm 'restore original photo'
# Test merge topology and a commit message that looks like an export command.
git branch side
echo main > main.txt; git add main.txt; git commit -qm main
git switch -q side
echo side > side.txt; git add side.txt; git commit -qm $'side\n\nM 100644 fake site/content/img/a.jpg\ndone'
git switch -q main; git merge -q --no-ff side -m merge
"${im[@]}" "$photo" -resize 300x300 -strip -quality 75 "$photo.tmp.jpg"
mv "$photo.tmp.jpg" "$photo"
git add "$photo"; git commit -qm 'chore: optimize existing website images'
opt=$(git rev-parse HEAD)
new=$(git rev-parse "HEAD:$photo")
echo later > later.txt; git add later.txt; git commit -qm later
tip=$(git rev-parse HEAD); tree=$(git rev-parse 'HEAD^{tree}')
count=$(git rev-list --count HEAD)
git clone -q --mirror --no-local "$repo" "$backup"
tools/compact-git-history --commit "$opt" --dry-run
[[ $(git rev-parse HEAD) == "$tip" && ! -e "$out" ]]
if tools/compact-git-history --commit HEAD --dry-run; then echo 'accepted non-image commit' >&2; exit 1; fi
if tools/compact-git-history --commit "$opt" --apply --output "$repo/nested" --backup "$backup"; then echo 'accepted nested output' >&2; exit 1; fi
tools/compact-git-history --commit "$opt" --apply --output "$out" --backup "$backup"
[[ $(git rev-parse HEAD) == "$tip" ]]
[[ $(git -C "$backup" rev-parse main) == "$tip" ]]
[[ $(git -C "$out" rev-parse 'main^{tree}') == "$tree" ]]
[[ $(git -C "$out" rev-list --count main) == "$count" ]]
[[ -z $(git -C "$out" remote) && -z $(git -C "$out" status --porcelain) ]]
[[ $(git -C "$out" rev-list --count --merges main) == 1 ]]
[[ $(git -C "$out" log --format=%B --all | grep -c '^M 100644 fake site/content/img/a.jpg$') == 1 ]]
# Original stays reachable via an explicitly out-of-scope path; historical JPEGs are optimized.
first=$(git -C "$out" rev-list --max-parents=0 main)
[[ $(git -C "$out" rev-parse "$first:$photo") == "$new" ]]
[[ $(git -C "$out" rev-parse "$first:other/untouched.jpg") == "$old" ]]
second=$(git -C "$out" log --format=%H --grep='^different photo$' main)
[[ $(git -C "$out" rev-parse "$second:$photo") == "$different" ]]
if tools/compact-git-history --commit "$opt" --apply --output "$out" --backup "$backup"; then echo 'accepted existing output' >&2; exit 1; fi
# A second repository verifies actual pruning when there are no other references.
repo2=$work/source2; git init -q -b main "$repo2"; cd "$repo2"
git config user.name Test; git config user.email test@example.invalid
mkdir -p tools site/content/img site/content/images; cp "$script" tools/
cp "$repo/other/untouched.jpg" "site/content/images/旧 photo.jpg"
git add .; git commit -qm original
old2=$(git rev-parse "HEAD:site/content/images/旧 photo.jpg")
git mv "site/content/images/旧 photo.jpg" site/content/img/a.jpg
git commit -qm "move image directory"
cp "$repo/$photo" site/content/img/a.jpg; git add .; git commit -qm optimize
opt2=$(git rev-parse HEAD)
git clone -q --mirror --no-local "$repo2" "$work/backup2.git"
"$script" --source "$repo2" --commit "$opt2" --apply --output "$work/out2" --backup "$work/backup2.git"
first2=$(git -C "$work/out2" rev-list --max-parents=0 main)
[[ $(git -C "$work/out2" rev-parse "$first2:site/content/images/旧 photo.jpg") == $(git rev-parse HEAD:site/content/img/a.jpg) ]]
[[ $(git -C "$work/out2" rev-parse "main^{tree}") == $(git rev-parse "main^{tree}") ]]
if git -C "$work/out2" cat-file -e "$old2" 2>/dev/null; then echo 'old object retained' >&2; exit 1; fi
# The rewritten optimization commit is intentionally empty; never reuse it.
rewritten_opt=$(git -C "$work/out2" log --format=%H --grep='^optimize$' main)
if "$script" --source "$work/out2" --commit "$rewritten_opt" --dry-run; then echo 'accepted already compacted commit' >&2; exit 1; fi
# A valid-looking image-only commit not merged into main must be rejected.
git switch -q -c unmerged
printf 'smaller' > site/content/img/a.jpg
git add site/content/img/a.jpg; git commit -qm unmerged
if "$script" --source "$repo2" --commit HEAD --dry-run; then echo 'accepted unmerged optimization commit' >&2; exit 1; fi
git switch -q main
echo 'PASS: isolated rewrite, exact tip tree, merge topology, message integrity, historical directory migration, scoped replacements, backup, guards and physical pruning'
