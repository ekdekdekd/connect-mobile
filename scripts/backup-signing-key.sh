#!/usr/bin/env bash
# Copies the Android signing key to a drive you keep offline.
# Usage: scripts/backup-signing-key.sh /Volumes/<drive>/<folder>
set -euo pipefail
dest="${1:?Give a folder on an offline drive}"
cd "$(dirname "$0")/../android"
mkdir -p "$dest"
for file in app/upload-ci.keystore key.properties; do
  cp "$file" "$dest/"
  cmp "$file" "$dest/$(basename "$file")"
done
echo "Copied and checked: $dest"
