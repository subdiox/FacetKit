#!/bin/bash
# Optional offline macOS shader cache for the default Apple GPU path.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Vendor
dir=$(mktemp -d "$PWD/Vendor/metal.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
sed -n '/^static NSString \*source = @R"($/,/^)"\;$/p' Sources/FKNative/FKRenderer.mm | sed '1d;$d' >"$dir/Facet.metal"
test -s "$dir/Facet.metal"
xcrun -sdk macosx metal -mmacosx-version-min=15.7 -DFK_PORTABLE=0 -DFK_ATLAS=0 -c "$dir/Facet.metal" -o "$dir/Facet.air"
xcrun -sdk macosx metallib "$dir/Facet.air" -o "$dir/Facet.metallib"
python3 - "$dir" <<'PY'
from pathlib import Path
import sys
d=Path(sys.argv[1])
h=14695981039346656037
for b in b'\n'+(d/'Facet.metal').read_bytes():
    h=((h^b)*1099511628211)&((1<<64)-1)
with (d/'FKShader.h').open('w') as f:
    f.write(f'static constexpr uint64_t shaderHash={h}ULL;\n')
    f.write('static const unsigned char shaderData[]={\n')
    data=(d/'Facet.metallib').read_bytes()
    for i in range(0,len(data),24):
        f.write(','.join(map(str,data[i:i+24]))+',\n')
    f.write('};\n')
PY
mv "$dir/FKShader.h" Vendor/FKShader.h
