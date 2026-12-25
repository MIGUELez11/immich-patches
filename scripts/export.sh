#!/usr/bin/env bash
# Writes the commits in src/ back to patches/. The commit subject is the patch path.
# The text above the first "diff --git" of an existing patch is kept.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
src="$root/src"

if [[ -n "$(git -C "$src" status --porcelain --untracked-files=no)" ]]; then
  echo "error: src/ has uncommitted changes. Amend them into the commit of their patch." >&2
  exit 1
fi

for commit in $(git -C "$src" rev-list --reverse patch-base..HEAD); do
  patch=$(git -C "$src" log -1 --format=%s "$commit")
  if [[ ! "$patch" =~ ^(upstream|custom)/[a-z0-9-]+\.patch$ ]]; then
    echo "error: commit subject '$patch' is not a patch path" >&2
    exit 1
  fi
  file="$root/patches/$patch"
  header=""
  if [[ -f "$file" ]]; then
    header=$(sed '/^diff --git /,$d' "$file")
  fi
  {
    if [[ -n "$header" ]]; then printf '%s\n\n' "$header"; fi
    git -C "$src" diff --no-ext-diff --abbrev=9 "$commit^" "$commit"
  } > "$file.tmp"
  mv "$file.tmp" "$file"
  grep -qxF "$patch" "$root/patches/series" || echo "warning: $patch is not in patches/series" >&2
  echo "Wrote patches/$patch"
done
