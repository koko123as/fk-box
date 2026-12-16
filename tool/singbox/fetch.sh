#!/usr/bin/env bash
# Usage: tool/singbox/fetch.sh <linux|windows|macos> <x64|arm64>
set -euo pipefail

cd "$(dirname "$0")/../.."

version="${SINGBOX_VERSION:-1.14.9}"
os="${1:?os}"
arch="${2:?arch}"

case "$arch" in
  x64 | amd64) goarch=amd64 arch=x64 ;;
  arm64) goarch=arm64 ;;
  *) echo "no sing-box release for architecture $arch" >&2; exit 1 ;;
esac
case "$os" in
  linux) asset="sing-box-$version-linux-$goarch.tar.gz" key="linux-$arch" ;;
  windows) asset="sing-box-$version-windows-$goarch.zip" key="windows-$arch" ;;
  macos) asset="sing-box-$version-darwin-$goarch.tar.gz" key=macos ;;
  *) echo "no sing-box release for $os" >&2; exit 1 ;;
esac

sums="tool/singbox/sing-box-$version.sha256"
expected="$(awk -v name="$asset" '$2 == name { print $1 }' "$sums")"
if [[ -z "$expected" ]]; then
  echo "$sums has no checksum for $asset" >&2
  exit 1
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 -o "$work/$asset" \
  "https://github.com/SagerNet/sing-box/releases/download/v$version/$asset"

if command -v sha256sum >/dev/null; then
  actual="$(sha256sum "$work/$asset" | cut -d' ' -f1)"
else
  actual="$(shasum -a 256 "$work/$asset" | cut -d' ' -f1)"
fi
if [[ "$actual" != "$expected" ]]; then
  echo "$asset: sha256 $actual, expected $expected" >&2
  exit 1
fi

case "$asset" in
  *.zip)
    python=''
    for candidate in python3 python; do
      if "$candidate" -c 'import zipfile' >/dev/null 2>&1; then
        python="$candidate"
        break
      fi
    done
    [[ -n "$python" ]] || { echo 'extracting a zip needs Python' >&2; exit 1; }
    "$python" -m zipfile -e "$work/$asset" "$work/out"
    ;;
  *) mkdir -p "$work/out" && tar -xzf "$work/$asset" -C "$work/out" ;;
esac

src="$work/out/${asset%.zip}"
src="${src%.tar.gz}"
dest=".singbox/$key"
rm -rf "$dest"
mkdir -p "$dest"
for file in "$src"/*; do
  [[ "$(basename "$file")" == LICENSE ]] && continue
  cp "$file" "$dest/"
done
chmod +x "$dest"/sing-box* 2>/dev/null || true
ls -l "$dest"
