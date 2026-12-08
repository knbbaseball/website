#!/usr/bin/env bash
set -euo pipefail
verify=$(cd "$(dirname "$0")/../tools" && pwd)/verify-compact-git-history
compact=$(cd "$(dirname "$0")/../tools" && pwd)/compact-git-history
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/mock-bin"
# Test the verifier's invocation and failure handling without an installed Hugo.
cat > "$work/mock-bin/hugo" <<'MOCK'
#!/usr/bin/env bash
set -eu
[[ $HUGO_ENV == production && $HUGO_ENABLEGITINFO == true ]]
[[ -n $HUGO_RESOURCEDIR && -f site/content/img/a.jpg ]]
while [[ $# -gt 0 ]]; do
  if [[ $1 == --destination ]]; then mkdir -p "$2"; echo '<html>fixture</html>' > "$2/index.html"; exit 0; fi
  shift
done
exit 1
MOCK
chmod +x "$work/mock-bin/hugo"
export PATH="$work/mock-bin:$PATH"
repo=$work/source; remote=$work/remote.git; backup=$work/backup.git; output=$work/output
mkdir "$repo"; cd "$repo"; git init -q -b main; git config user.name Test; git config user.email test@example.invalid
mkdir -p tools site/content/img; cp "$compact" tools/; chmod +x tools/compact-git-history
# The compactor works on blob IDs, not decoded pixels; use random fixture data.
head -c 600000 /dev/urandom > site/content/img/a.jpg
git add .; git commit -qm initial
head -c 15000 /dev/urandom > site/content/img/a.jpg
git add .; git commit -qm optimize
opt=$(git rev-parse HEAD)
git clone -q --bare --no-local "$repo" "$remote"
git remote add origin "$remote"; git fetch -q origin
git clone -q --mirror --no-local "$remote" "$backup"
"$verify" pre "$backup" "$output" "$opt"
tools/compact-git-history --commit "$opt" --apply --backup "$backup" --output "$output"
"$verify" post "$backup" "$output"
if "$verify" pre "$backup" "$output" "$opt"; then echo 'FAIL existing output accepted'; exit 1; fi
# A changed remote ref must fail even though local tracking data is unchanged.
git -C "$remote" branch extra main
if "$verify" post "$backup" "$output"; then echo 'FAIL changed remote accepted'; exit 1; fi
git -C "$remote" branch -D extra >/dev/null
# An altered output commit must fail.
git -C "$output" config user.name Test; git -C "$output" config user.email test@example.invalid
printf 'wrong\n' > "$output/extra"; git -C "$output" add extra; git -C "$output" commit -qm bad
if "$verify" post "$backup" "$output"; then echo 'FAIL changed tree accepted'; exit 1; fi
printf '\nPASS: pre/post, isolated rewrite, existing output, changed remote and changed output rejection (mock Hugo)\n'
