#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Sample/Models
if [[ $# -ne 1 || ! -f "$1" || "$1" != *.model3.json ]]; then
  echo "Usage: bash Scripts/sample.sh /path/to/Hiyori/Hiyori.model3.json" >&2
  exit 1
fi
src=$(cd "$(dirname "$1")" && pwd -P)
dst="$PWD/Sample/Models/Character"
if [[ -e "$dst" || -L "$dst" || "$dst/" == "$src/"* || -n "$(find "$src" -type l -print -quit)" ]]; then
  echo "Use a separate, trusted model folder without symlinks. Move any existing Sample/Models/Character aside first." >&2
  exit 1
fi
cp -R "$src" "$dst"
printf '%s' "$(basename "$1")" > Sample/Models/manifest.txt
