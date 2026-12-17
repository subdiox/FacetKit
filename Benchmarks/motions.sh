#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
python3 "$here/motions.py" "$FK_MOTIONS"
FK_ENGINE=official "$1" "$FK_RESOURCES/Hiyori/Hiyori.model3.json"
for model in "$FK_RESOURCES"/*/*.model3.json "${FK_KEI:-}";do
 if [[ -n "$model" ]];then FK_ENGINE=official FK_ASSETS="$FK_MOTIONS" "$1" "$model";fi
done
