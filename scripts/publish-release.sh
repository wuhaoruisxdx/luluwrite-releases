#!/usr/bin/env bash
set -euo pipefail
repo=wuhaoruisxdx/luluwrite-releases
stage=${1:?Usage: bash scripts/publish-release.sh PREPARED_DIRECTORY}
version=$(jq -er .version "$stage/latest.json")
tag="v$version"
notes=".github/releases/$tag.md"
test -s "$notes"
verify_sums() {
  if command -v sha256sum >/dev/null; then sha256sum -c SHA256SUMS; else shasum -a 256 -c SHA256SUMS; fi
}
(cd "$stage" && verify_sums)
state=$(gh release list --repo "$repo" --limit 100 --json tagName,isDraft | jq -r --arg tag "$tag" '.[] | select(.tagName == $tag) | .isDraft')
if [[ -z "$state" ]]; then
  gh release create "$tag" --repo "$repo" --target main --draft --title "LuluWrite $version" --notes-file "$notes"
  state=true
fi
if [[ "$state" == true ]]; then
  dmg="LuluWrite_${version}_universal.dmg"
  mac="LuluWrite_${version}_universal.app.tar.gz"
  win="LuluWrite_${version}_x64-setup.exe"
  gh release upload "$tag" --repo "$repo" --clobber "$stage/$dmg" "$stage/$mac" "$stage/$mac.sig" "$stage/$win" "$stage/$win.sig" "$stage/latest.json" "$stage/SHA256SUMS"
fi
verify=$(mktemp -d)
trap 'rm -rf "$verify"' EXIT
gh release download "$tag" --repo "$repo" --dir "$verify"
(cd "$verify" && verify_sums)
cmp "$stage/SHA256SUMS" "$verify/SHA256SUMS"
if [[ "$state" == true ]]; then
  gh release edit "$tag" --repo "$repo" --draft=false --latest
fi
gh release view "$tag" --repo "$repo" --json url,isDraft
