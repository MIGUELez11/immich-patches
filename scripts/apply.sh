#!/usr/bin/env bash
# Checks out Immich into src/ and applies patches/series, one commit per patch.
# Usage: scripts/apply.sh [tag]    Default: the tag in immich_version.txt
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tag=${1:-$(<"$root/immich_version.txt")}
src="$root/src"

if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "error: '$tag' is not a release tag of the form v1.2.3" >&2
  exit 1
fi
if [[ -e "$src" ]]; then
  echo "error: $src exists. Export your changes, then delete it." >&2
  exit 1
fi

git clone --quiet --depth 1 --branch "$tag" -c advice.detachedHead=false \
  https://github.com/immich-app/immich.git "$src"
git -C "$src" config user.name immich-patches
git -C "$src" config user.email immich-patches@localhost
git -C "$src" config commit.gpgsign false
git -C "$src" tag patch-base

while IFS= read -r patch; do
  echo "Applying $patch"
  if ! git -C "$src" apply --index "$root/patches/$patch"; then
    echo "error: $patch does not apply to Immich $tag" >&2
    exit 1
  fi
  git -C "$src" commit --quiet --no-verify -m "$patch"
done < <(grep -vE '^[[:space:]]*(#|$)' "$root/patches/series")
echo "Immich $tag with all patches is in $src"
