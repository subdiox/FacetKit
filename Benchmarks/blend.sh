#!/bin/bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
clang++ -O3 -std=c++17 -fobjc-arc -I"$1/Framework/src/Rendering/Metal/Shaders" "$here/Blend.mm" -framework Metal -framework Foundation -o "$2/Blend"
"$2/Blend" "$2/FrameworkMetallibs" "$here/../Sources/FKNative/FKRenderer.mm"
