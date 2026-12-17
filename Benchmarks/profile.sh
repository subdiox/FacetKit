#!/bin/bash
set -euo pipefail
binary=$1
shift
for model;do
 echo "$(basename "$model")"
 for mode in official native native official;do
   FK_ENGINE=$mode "$binary" "$model"
 done
done
