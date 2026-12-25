#!/usr/bin/env bash
# Steps between applying the patches and generating code.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
mobile="$root/src/mobile"

# rehash-in-place-edits.patch adds a column and keeps the schema version. The Drift generator
# stops when the schema differs from the snapshot of the same version, so remove that snapshot.
# The generator writes it again from the patched schema.
if grep -qxF 'upstream/rehash-in-place-edits.patch' "$root/patches/series"; then
  version=$(sed -n 's/^ *int get schemaVersion => \([0-9][0-9]*\);$/\1/p' "$mobile/lib/data/db/main/database.dart")
  if [[ ! "$version" =~ ^[0-9]+$ ]]; then
    echo "error: could not read schemaVersion from database.dart" >&2
    exit 1
  fi
  rm "$mobile/drift_schemas/main/drift_schema_v${version}.json"
fi
