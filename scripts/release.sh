#!/usr/bin/env bash
# Signs the APK of a successful build with the local key and publishes a GitHub release.
# Usage: scripts/release.sh <run id> [--sign-only]
# The key is in signing/ (not in git). Android only installs an update signed with the same key.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
repo=MIGUELez11/immich-patches
run=${1:?usage: scripts/release.sh <run id> [--sign-only]}
java=(mise exec java@21.0.2 --)
tools="$root/.tools/build-tools"

IFS=$'\t' read -r conclusion branch sha < <(gh run view "$run" -R "$repo" \
  --json conclusion,headBranch,headSha --jq '[.conclusion, .headBranch, .headSha] | @tsv')
if [[ "$conclusion" != success || "$branch" != main ]]; then
  echo "error: run $run is '$conclusion' on '$branch', not a successful build of main" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
gh run download "$run" -R "$repo" -D "$work"
apk=$(find "$work" -name app-release.apk)
tag=$(basename "$(dirname "$apk")"); tag=${tag#immich-patched-}; tag=${tag%-debug-signed}
if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "error: could not read the Immich version from the artifact name" >&2
  exit 1
fi

n=1
while gh release view "$tag-$n" -R "$repo" >/dev/null 2>&1; do n=$((n + 1)); done
mkdir -p out
out="out/immich-patched-$tag-$n.apk"
"$tools/zipalign" -c 4 "$apk"
"${java[@]}" "$tools/apksigner" sign --ks signing/release.jks --ks-key-alias immich-patches \
  --ks-pass file:signing/password --out "$out" "$apk"
"${java[@]}" "$tools/apksigner" verify --print-certs "$out" | grep 'SHA-256' | head -1
rm -f "$out.idsig"
"$tools/aapt2" dump badging "$out" | grep -E '^(package|application-label:)'
(cd out && sha256sum "$(basename "$out")" | tee "$(basename "$out").sha256")
[[ "${2:-}" == --sign-only ]] && exit 0

gh release create "$tag-$n" "$out" "$out.sha256" -R "$repo" --target "$sha" --title "Immich $tag, patch set $n" \
  --notes "Unofficial build of Immich $tag with the [patches](https://github.com/$repo/tree/$sha/patches) of this repository. Built by GitHub in [this run](https://github.com/$repo/actions/runs/$run) and signed locally."
