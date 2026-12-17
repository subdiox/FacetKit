# Metal comparison

## Current blend and motion revision

Apple M4 Pro, macOS 27.3, Native 5-r.5, Core 6.0.1, 1160 × 1052 BGRA8, optimized build with precompiled FacetKit shaders. Each engine runs twice in ABBA order with 30 warm-ups and 300 measured frames per trial. [Paired samples](Samples.md) and [correctness checks](Parity.md) are available.

### Angle input and rendering

Each trial waits for GPU completion. The table averages the two medians and two P95s in microseconds. MAE compares channel values at three frames on a 0–255 scale. This sweep excludes clip playback and physics.

| Model | Official µs | FacetKit µs | Reduction | Official P95 | FacetKit P95 | MAE |
|---|---:|---:|---:|---:|---:|---:|
| Ren | 3851.49 | 1932.23 | 49.8% | 5456.02 | 2615.96 | 0.0001 |
| kei_vowels_pro | 242.64 | 187.96 | 22.5% | 347.77 | 232.12 | 0.0007 |
| Haru | 323.44 | 265.66 | 17.9% | 370.89 | 283.89 | 0.0000 |
| Hiyori | 351.96 | 246.59 | 29.9% | 489.44 | 275.00 | 0.0000 |
| Mao | 380.56 | 245.52 | 35.5% | 481.86 | 294.71 | 0.0006 |
| Mark | 226.73 | 191.56 | 15.5% | 322.94 | 225.54 | 0.0000 |
| Natori | 346.46 | 226.69 | 34.6% | 421.86 | 246.50 | 0.0000 |
| Rice | 329.52 | 222.52 | 32.5% | 435.89 | 247.79 | 0.0002 |
| Wanko | 175.06 | 140.15 | 19.9% | 235.15 | 161.92 | 0.0000 |

### Motion, physics and rendering at a 120 Hz target

Each cell is official / FacetKit. Each trial starts a fresh process. Both engines loop the first clip of the first sorted motion group from the motion file, without manifest fade overrides. Both restore the parameter baseline, update motion, physics and Core, draw and wait for completion. First measures time from inside main through the first GPU completion. CPU represents process CPU time over wall time during pacing, with one core equal to 100%. End and peak RSS exclude some GPU allocations. The first four metrics are means. Late counts sum missed offscreen deadlines over 600 frames per engine per model.

| Model | First ms | CPU % | End RSS MiB | Peak RSS MiB | Late frames |
|---|---:|---:|---:|---:|---:|
| Ren | 104.41 / 71.43 | 33.03 / 21.99 | 61.91 / 34.86 | 74.39 / 46.34 | 12 / 0 |
| kei_vowels_pro | 92.88 / 68.14 | 8.27 / 4.80 | 56.91 / 32.24 | 71.85 / 45.30 | 0 / 0 |
| Haru | 107.68 / 84.43 | 9.57 / 6.67 | 73.75 / 49.11 | 88.56 / 61.95 | 0 / 0 |
| Hiyori | 108.71 / 86.41 | 11.13 / 6.16 | 74.26 / 48.97 | 90.10 / 63.06 | 0 / 0 |
| Mao | 119.62 / 99.35 | 16.44 / 7.68 | 60.10 / 34.44 | 75.80 / 48.22 | 0 / 1 |
| Mark | 95.91 / 67.33 | 7.92 / 5.50 | 56.77 / 31.95 | 70.80 / 44.62 | 0 / 0 |
| Natori | 96.48 / 70.84 | 8.37 / 5.53 | 58.92 / 33.63 | 74.56 / 47.25 | 0 / 0 |
| Rice | 110.02 / 80.50 | 9.25 / 4.17 | 74.71 / 49.13 | 89.50 / 62.11 | 0 / 0 |
| Wanko | 85.89 / 57.70 | 2.78 / 2.66 | 44.34 / 19.66 | 46.80 / 20.59 | 0 / 0 |

The sweep recorded 12 official and one FacetKit late completion across 5,400 frames each. The single FacetKit miss occurred on Mao. Wanko showed a small CPU margin. A separate ABBA repeat for those models follows.

| Model | First ms | CPU % | End RSS MiB | Peak RSS MiB | Late frames |
|---|---:|---:|---:|---:|---:|
| Mao | 121.45 / 94.55 | 17.32 / 8.29 | 60.16 / 34.28 | 75.84 / 48.07 | 0 / 0 |
| Wanko | 88.42 / 58.88 | 5.85 / 4.99 | 44.20 / 19.68 | 46.70 / 20.61 | 0 / 0 |

Neither engine missed a deadline in this repeat. CPU varied considerably on Wanko. The short runs do not establish a persistent margin. Background activity, clocks and caches were uncontrolled. These numbers exclude window presentation, audio and UI work.

## Earlier renderer revision

The following historical runs use different workloads and precede the latest changes.


Local Apple M4 Pro, macOS 27.3, SDK for Native 5-r.5, Core 6.0.1, optimized Objective-C++ builds. Both renderers use the same textures, default parameters, angle input and 1160 × 1052 shared BGRA8 target. Each trial runs 30 warm-up frames and 300 measured frames. The order is official, FacetKit, FacetKit, official. Each row averages the two trial medians and the two trial P95s in microseconds. Lower is faster.

The timed region begins at the parameter write and ends after the Metal command buffer completes. Each frame waits for the GPU. Model loading, shader creation, readback, animations beyond changing one angle, SwiftUI, presentation and speech processing are outside that region. These are single-frame costs. They cannot predict display FPS.

| Model | Official µs | FacetKit µs | Reduction | Official P95 | FacetKit P95 | MAE |
|---|---:|---:|---:|---:|---:|---:|
| kei_vowels_pro | 264.62 | 203.64 | 23.0% | 352.64 | 220.96 | 0.0007 |
| Haru | 317.90 | 279.77 | 12.0% | 401.56 | 410.80 | 0.0000 |
| Hiyori | 356.98 | 267.06 | 25.2% | 413.02 | 313.98 | 0.0000 |
| Mao | 397.86 | 279.25 | 29.8% | 446.85 | 297.86 | 0.0006 |
| Mark | 245.06 | 195.38 | 20.3% | 288.83 | 215.38 | 0.0000 |
| Natori | 346.29 | 236.05 | 31.8% | 419.16 | 255.48 | 0.0000 |
| Ren | 3375.07 | 2427.66 | 28.1% | 4815.43 | 4656.29 | 0.0001 |
| Rice | 320.44 | 213.46 | 33.4% | 422.44 | 277.94 | 0.0002 |
| Wanko | 163.48 | 137.11 | 16.1% | 223.12 | 154.06 | 0.0000 |

MAE is mean absolute channel difference on a 0–255 scale at frames 100, 200 and 300 of the last trial of each renderer, rounded to four decimals. The reported differences do not prove pixel equivalence across all frames or blend combinations. The official renderer uses its own depth attachment and mask layout. FacetKit uses a separate tile-local coverage attachment on this GPU. Power, clocks and other processes were not controlled. A forced texture fallback trial on this Mac was slower than the official renderer for Ren. These results apply to the native tile-local path.

Haru had a slower P95 in the full sweep despite a lower median. Ren's first sweep before this one gave 4801 vs 4847 µs at P95. Two more independent ABBA blocks after this sweep gave 4242 vs 3716 µs and 4365 vs 4722 µs. The tail varies in both directions. Bounding nested composites to their projected geometry reduced Ren's median in the full sweep from a previously recorded 3369 to 2428 µs, with MAE still 0.0001.

## Physics and rendering in separate processes

Every pair is **official / FacetKit**. Each ABBA run launches four fresh instances of the same program. Each instance constructs one engine and loads its model, textures, and physics. The Swift driver wraps the actual renderer, decodes model metadata and runs PhysicsRig. The reference uses CubismPhysics. Both stabilize, animate the same angle, step physics, update Core, draw and wait for completion. The harness bypasses other motion stages, audio, UI and presentation.

First measures from inside main through first GPU completion. It excludes OS launch before main. It includes device setup and local asset reads. OS and Metal caches were not flushed. CPU is process CPU time divided by elapsed time over 300 paced frames after 30 warm-ups. 100% equals one core. Memory is Mach resident size at the end and maximum resident size since launch. RSS does not include all GPU allocations or represent total energy. The first four metrics average two trials per engine. Late counts sum 600 submissions per engine that finished after their absolute target time. These are offscreen deadlines, not visible dropped frames. Background work including some local build and test jobs, power state, and clock scaling were uncontrolled.

### 60 Hz target

| Model | First ms | CPU % | End RSS MiB | Peak RSS MiB | Late frames |
|---|---:|---:|---:|---:|---:|
| kei_vowels_pro | 90.53 / 70.65 | 4.82 / 3.08 | 56.84 / 32.04 | 71.80 / 45.34 | 0 / 0 |
| Haru | 98.62 / 71.51 | 5.21 / 1.83 | 73.34 / 48.52 | 88.33 / 61.79 | 0 / 0 |
| Hiyori | 110.77 / 84.69 | 5.61 / 3.66 | 74.02 / 48.83 | 89.78 / 63.12 | 0 / 0 |
| Mao | 120.89 / 96.06 | 7.92 / 4.93 | 59.79 / 33.80 | 76.03 / 48.12 | 0 / 0 |
| Mark | 84.57 / 61.92 | 3.46 / 2.62 | 56.16 / 31.70 | 70.72 / 44.72 | 0 / 0 |
| Natori | 102.48 / 64.03 | 8.17 / 3.09 | 58.66 / 33.39 | 74.48 / 47.34 | 0 / 0 |
| Ren | 107.57 / 69.49 | 24.46 / 16.26 | 61.36 / 34.72 | 73.96 / 46.34 | 0 / 0 |
| Rice | 100.60 / 63.40 | 5.21 / 1.17 | 74.62 / 49.04 | 89.31 / 62.23 | 0 / 0 |
| Wanko | 88.88 / 60.27 | 3.16 / 2.45 | 43.99 / 19.46 | 46.69 / 20.66 | 0 / 0 |

Before introducing offline shader preparation and selective pipeline creation, the first two Kei trials measured 212.99 and 70.96 ms. The faster follow-up measurements cannot isolate compiler time from cache effects. The 60 Hz run predates the final allocation hooks, tint correction and fast paths below.

### 120 Hz target

| Model | First ms | CPU % | End RSS MiB | Peak RSS MiB | Late frames |
|---|---:|---:|---:|---:|---:|
| kei_vowels_pro | 88.50 / 67.17 | 7.92 / 4.40 | 56.91 / 32.11 | 71.72 / 45.28 | 0 / 0 |
| Haru | 107.45 / 80.10 | 8.97 / 5.54 | 73.28 / 48.66 | 88.53 / 61.79 | 0 / 0 |
| Hiyori | 109.75 / 83.58 | 10.62 / 5.69 | 74.16 / 48.90 | 90.00 / 63.09 | 0 / 0 |
| Mao | 120.06 / 89.16 | 14.11 / 7.47 | 59.84 / 34.02 | 75.75 / 48.07 | 0 / 0 |
| Mark | 76.79 / 64.35 | 5.27 / 3.23 | 56.22 / 31.71 | 70.82 / 44.65 | 0 / 0 |
| Natori | 105.43 / 64.80 | 11.03 / 3.20 | 58.71 / 33.55 | 74.59 / 47.25 | 0 / 0 |
| Ren | 105.95 / 71.12 | 25.16 / 27.02 | 61.56 / 34.82 | 74.16 / 46.36 | 25 / 0 |
| Rice | 106.20 / 66.91 | 3.83 / 2.17 | 74.82 / 49.15 | 89.64 / 62.21 | 0 / 0 |
| Wanko | 75.57 / 47.42 | 1.88 / 2.13 | 44.11 / 19.55 | 46.73 / 20.65 | 0 / 4 |

The full 120 Hz run included the allocation hooks and tint correction. Ren and Wanko used more CPU than the reference in this run. Wanko missed four absolute deadlines. Both full sweeps preceded the final restriction of physics input reads to active IDs and reuse of render pass descriptors. The 37 Hz translation-scale correction concerns the separate variant fixture. See [physics checks](Physics.md).

### Final follow-up across nine models

The final implementation restricts physics input reads to active IDs and reuses render pass descriptors across nested groups. Ren, Wanko and Haru ran first because of the CPU and P95 exceptions above. The remaining six then ran as a second block. The 60 Hz table above describes the earlier revision. The final follow-up ran the unpaced renderer and the 120 Hz physics profile. Both reference and FacetKit varied between runs, so changes in timings cannot be attributed solely to the optimizations.

| Model | Official µs | FacetKit µs | Reduction | Official P95 | FacetKit P95 | MAE |
|---|---:|---:|---:|---:|---:|---:|
| Ren | 3560.32 | 2012.42 | 43.5% | 5047.00 | 4529.42 | 0.0001 |
| Wanko | 178.71 | 146.45 | 18.0% | 217.16 | 188.67 | 0.0000 |
| Haru | 289.38 | 268.36 | 7.3% | 412.39 | 310.12 | 0.0000 |
| kei_vowels_pro | 304.02 | 196.17 | 35.5% | 990.88 | 303.09 | 0.0007 |
| Hiyori | 359.91 | 260.94 | 27.5% | 476.81 | 301.04 | 0.0000 |
| Mark | 245.77 | 200.46 | 18.4% | 317.86 | 231.85 | 0.0000 |
| Mao | 395.73 | 282.12 | 28.7% | 443.69 | 311.60 | 0.0006 |
| Rice | 322.12 | 233.94 | 27.4% | 363.71 | 270.62 | 0.0002 |
| Natori | 345.71 | 235.04 | 32.0% | 398.44 | 308.48 | 0.0000 |

120 Hz target with physics, official / FacetKit

| Model | First ms | CPU % | End RSS MiB | Peak RSS MiB | Late frames |
|---|---:|---:|---:|---:|---:|
| Ren | 98.67 / 73.47 | 34.58 / 26.33 | 61.52 / 34.91 | 74.03 / 46.38 | 141 / 15 |
| Wanko | 87.08 / 60.79 | 4.60 / 4.04 | 44.09 / 19.46 | 46.67 / 20.54 | 0 / 0 |
| Haru | 104.87 / 78.90 | 9.04 / 5.62 | 73.28 / 48.59 | 88.32 / 61.77 | 0 / 0 |
| kei_vowels_pro | 89.03 / 68.52 | 7.77 / 4.45 | 56.83 / 32.00 | 71.61 / 45.22 | 0 / 0 |
| Hiyori | 111.59 / 86.18 | 10.98 / 6.04 | 74.13 / 48.82 | 89.84 / 63.04 | 0 / 0 |
| Mark | 87.87 / 66.09 | 6.72 / 4.00 | 56.16 / 31.60 | 70.68 / 44.56 | 0 / 0 |
| Mao | 126.47 / 97.61 | 14.27 / 7.26 | 59.93 / 33.93 | 75.90 / 48.09 | 0 / 0 |
| Rice | 109.17 / 82.75 | 11.82 / 6.47 | 74.37 / 49.08 | 89.17 / 62.13 | 0 / 1 |
| Natori | 100.43 / 75.07 | 11.79 / 6.75 | 58.77 / 33.42 | 74.50 / 47.17 | 1 / 0 |

Ren still had 15 late completions out of 600. The comparison does not establish a guaranteed minimum frame rate, a sustained power advantage, or a win on every device. [Raw paired samples](Samples.md) include both the initial and final sweeps.

## Reproduction

Run in the package directory with a locally prepared SDK. Use a fresh output directory for each SDK revision. The full shader build includes 477 libraries. Both the SDK and the build products stay local.

```sh
sdk=/path/to/CubismSdkForNative-5-r.5
out=.build/official
bash Scripts/shaders.sh
bash Benchmarks/official.sh "$sdk" "$out"
bash Benchmarks/run.sh "$sdk" "$out" "$FK_KEI" \
  "$FK_RESOURCES"/{Hiyori/Hiyori,Haru/Haru,Mao/Mao,Natori/Natori,Mark/Mark,Rice/Rice,Wanko/Wanko,Ren/Ren}.model3.json > .build/results.log
python3 Benchmarks/report.py .build/results.log
```

Each raw row contains median/P95 pairs for CPU submission, GPU elapsed time and completion time in microseconds. Pass only models you have installed. The official SDK sources are built separately with their own compiler settings. Set FK_TEST_PORTABLE=1 for a diagnostic run of the texture fallback.

For isolated measurements, after building Compare on an Apple GPU Mac, run the following commands. Remove FK_REQUIRE_OFFLINE to permit runtime compilation. This flag checks whether the generated library loaded. Regenerate it after shader changes.

```sh
models=("$FK_KEI" "$FK_RESOURCES"/*/*.model3.json)
FK_REQUIRE_OFFLINE=1 FK_DYNAMICS=1 bash Benchmarks/profile.sh "$out/Compare" "${models[@]}" > .build/60.log
FK_REQUIRE_OFFLINE=1 FK_DYNAMICS=1 FK_120HZ=1 bash Benchmarks/profile.sh "$out/Compare" "${models[@]}" > .build/120.log
python3 Benchmarks/resources.py .build/60.log
python3 Benchmarks/resources.py .build/120.log
```
