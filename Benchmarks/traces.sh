#!/bin/bash
set -euo pipefail
exe=$1
mkdir -p "$2"
out=$(cd "$2" && pwd)
shift 2
for model;do
  name=$(basename "$model")
  FK_ENGINE=official FK_TRACE="$out/$name.bin" "$exe" "$model"
  FK_ENGINE=official FK_COLD=1 FK_TRACE="$out/cold-$name.bin" "$exe" "$model"
done
