#!/usr/bin/env bash
# Create a new HarmonyOS project from this template.
# Usage: new-project.sh <target-dir> [bundleName] [appName]
# Defaults: bundleName=cn.konghaomin.rss  appName=NeoRss
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEST="${1:?usage: new-project.sh <target-dir> [bundleName] [appName]}"
BUNDLE="${2:-cn.konghaomin.rss}"
APPNAME="${3:-NeoRss}"

if [ -e "$DEST" ] && [ -n "$(ls -A "$DEST" 2>/dev/null)" ]; then
  echo "target exists and is not empty: $DEST" >&2
  exit 1
fi
mkdir -p "$DEST"
cp -a "$SRC/." "$DEST/"
rm -rf "$DEST/.hvigor" "$DEST/oh_modules" "$DEST/entry/oh_modules" "$DEST/entry/build" "$DEST/build" "$DEST/entry/.preview" "$DEST/entry/.cxx"

# replace placeholders in text files only
while IFS= read -r -d '' f; do
  sed -i "s/com\.example\.hosapp/$BUNDLE/g; s/NeoRss/$APPNAME/g" "$f"
done < <(grep -rlZ --binary-files=without-match -e 'com\.example\.hosapp' -e 'NeoRss' "$DEST" --exclude-dir=.hvigor --exclude-dir=oh_modules)

echo "created: $DEST (bundle=$BUNDLE, app=$APPNAME)"
