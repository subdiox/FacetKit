#!/bin/bash
set -euo pipefail
sdk=$(cd "$1" && pwd)
mkdir -p "$2/FrameworkMetallibs"
out=$(cd "$2" && pwd)
export F="$sdk/Framework/src" C="$sdk/Core" out
find "$F" \( -name '*.cpp' -o -name '*.mm' \) | grep -vE '/Rendering/(D3D|OpenGL|Vulkan)' | xargs -P 5 -I% bash -c 'f=$1; obj="$out/$(basename "$f").o"; [[ "$obj" -nt "$f" ]] || clang++ -std=c++17 -O3 -DNDEBUG -DCSM_TARGET_MAC_METAL -I"$C/include" -I"$F" -c "$f" -o "$obj"' _ %
cd "$F/Rendering/Metal/Shaders"
for name in MetalShaders VertShaderSrcBlend VertShaderSrcMaskedBlend;do
  xcrun -sdk macosx metal -c "$name.metal" -o "$out/$name.air"
  xcrun -sdk macosx metallib "$out/$name.air" -o "$out/FrameworkMetallibs/$name.metallib"
done
colors=(Normal Add AddGlow Darken Multiply ColorBurn LinearBurn Lighten Screen ColorDodge Overlay SoftLight HardLight LinearLight Hue Color)
alphas=(Over Atop Out ConjointOver DisjointOver)
for f in FragShaderSrc{,Mask,MaskInverted,MaskInvertedPremultipliedAlpha,MaskPremultipliedAlpha,PremultipliedAlpha}Blend; do
  for i in "${!colors[@]}";do
    for j in "${!alphas[@]}";do
      if ((i+j)); then echo "$f $i $j $f${colors[i]}${alphas[j]}";fi
    done
  done
done | xargs -P 5 -n4 bash -ec '
  target="$out/FrameworkMetallibs/$4.metallib"
  if [[ ! -s "$target" ]];then
    xcrun -sdk macosx metal -DCSM_ALPHA_BLEND_MODE="$3" -DCSM_COLOR_BLEND_MODE="$2" -c "$1.metal" -o "$out/$4.air"
    xcrun -sdk macosx metallib "$out/$4.air" -o "$target"
  fi
' _
