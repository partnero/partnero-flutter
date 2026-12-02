#!/usr/bin/env bash
# Copies the Partnero Swift SDK sources at the tag in VERSION into ios/partnero/Sources/partnero/Partnero.
# CocoaPods trunk no longer accepts new pods, so the SDK is compiled into the plugin for both CocoaPods and Swift Package Manager.
#
#   scripts/sync-swift-sdk.sh           update the copy to the pinned tag
#   scripts/sync-swift-sdk.sh 0.2.0     pin a new tag and update
#   scripts/sync-swift-sdk.sh --check   fail if the copy differs from the pinned tag
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
target="$root/ios/partnero/Sources/partnero/Partnero"
check=false
tag="$(tr -d '[:space:]' < "$target/VERSION")"

case "${1:-}" in
  --check) check=true ;;
  "") ;;
  *) tag="$1" ;;
esac

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

curl --fail --silent --show-error --location \
  "https://codeload.github.com/partnero/partnero-swift/tar.gz/refs/tags/$tag" \
  | tar -xz -C "$work" --strip-components=3 "partnero-swift-$tag/Sources/Partnero"
echo "$tag" > "$work/VERSION"

if $check; then
  if ! diff -r "$work" "$target"; then
    echo "The vendored Swift SDK differs from partnero-swift $tag. Run scripts/sync-swift-sdk.sh." >&2
    exit 1
  fi
  echo "The vendored Swift SDK matches partnero-swift $tag."
else
  rm -rf "$target"
  mkdir -p "$target"
  cp -R "$work/." "$target/"
  echo "Copied partnero-swift $tag into ios/partnero/Sources/partnero/Partnero."
fi
