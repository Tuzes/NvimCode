#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=${1:?Usage: scripts/package.sh vX.Y.Z [upstream-scrollview.tar.gz]}
[[ "$version" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
archive=$stage/scrollview.tar.gz
if [[ $# -ge 2 ]]; then
    cp -- "$2" "$archive"
else
    curl -fsSL --retry 3 https://codeload.github.com/dstein64/nvim-scrollview/tar.gz/refs/tags/v6.3.0 -o "$archive"
fi
echo "33d1a599090ed0249926334a9a435b50f23e7d83ec5e4f5e45c7db6c0e1449f6  $archive" | sha256sum -c -
name=NvimCode-$version
bundle=$stage/$name
mkdir -p "$bundle"/{vendor/nvim-scrollview,scripts,docs} dist
cp -r bin lua plugin README.md LICENSE "$bundle/"
cp scripts/standalone.lua "$bundle/scripts/"
cp docs/offline-ubuntu.md "$bundle/docs/"
tar xzf "$archive" --strip-components=1 -C "$bundle/vendor/nvim-scrollview" \
    nvim-scrollview-6.3.0/{LICENSE,README.md,autoload,doc,lua,plugin}
asset=$name-offline.tar.gz
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -czf "$stage/$asset" -C "$stage" "$name"
mv -- "$stage/$asset" dist/
(cd dist && sha256sum "$asset" > "$asset.sha256")
