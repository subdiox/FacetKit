# Metal and motion comparisons

Reference environment Apple M4 Pro, macOS 27.3, Native 5-r.5, Core 6.0.1. The SDK and models are local inputs. Only the benchmark executable links the reference Framework.

## Blending

The test draws 8,192 pixels per case using the official fragment libraries and the FacetKit shader source plus production blend state. It covers all 16 color × 5 alpha combinations and the two legacy additive and multiplicative modes. Each runs with no mask, mask and inverted mask, both alpha representations, two opacity and color treatments and four shader configurations covering tile, texture, framebuffer fetch and atlas paths.

| BGRA8 comparison | Before | After |
|---|---:|---:|
| Cases with a channel difference above 1 out of 3,936 | 680 | 0 |
| Maximum channel difference | 254 | 1 |
| Channels differing by more than 1 | 405,544 | 0 |
| Channels differing by exactly 1 | 90,364 | 27,912 |

The 32,243,712 pixels include low alpha and composite colors exceeding alpha. Corrections include burn, linear light and nonseparable color clipping, the order of operations near zero alpha and handling transparent results. The one-unit allowance is explicit. This tests fragment math with synthetic coverage. Mask geometry, atlas placement and nested passes depend on the full renderer and need separate image checks.

## Motion and expressions

Both macOS Debug and Release produced the same results. The test tolerance for parameter values is 0.00001.

* The generated suite combines seven curve patterns, three playback modes, four fade settings and two offsets. It covers linear, stepped, inverse stepped, restricted and unrestricted Bézier, vertical tangents, duplicate timestamps, early last keys, loop seams, a multi-loop jump and simultaneous events. Of 3,360 sampled updates, 1,755 previously exceeded tolerance and 504 had event differences. After correction the peak angle and opacity difference was zero. Event lists and finished state matched on every update.
* Sixteen overlapping transitions at 21 steps each exercise interrupted motion fades and additive, multiplicative, overwrite and absent expression channels. Maximum observed differences for both motion and expression were zero.
* Nine local models supplied 54 clips. With looping disabled, default parameter baselines and motion alone enabled, all Core parameter values matched at 11,726 sampled times. Samples include adjacent representable floats around keys read by both JSON parsers, fades, duration and interior times. A separate physics comparison matched all 20 traces.

Changes cover motion metadata defaults, Bézier root choice and arithmetic, loop origin and endpoint interpolation, event windows, pose parameters, interruption fades and expression accumulation. Parameter indices are bound at playback start and the saved parameter buffer is restored in bulk.

These checks cover finite inputs. Missing FPS uses the compatibility event path. Jumps of 1,024 periods or more use a bounded remainder calculation and the host can cap events per update. Ordering between different simultaneous clips, arbitrary seeking, reentrant callbacks and malformed assets have no general equivalence guarantee.

## Reproduction

Follow [benchmark setup](Performance.md#reproduction) first. Set FK_RESOURCES to the sample Resources directory including Hiyori and FK_KEI to the optional Kei manifest. Use a fresh directory for each trace generation.

```sh
export FK_MOTIONS="$(mktemp -d "$PWD/.build/motions.XXXXXXXX")"
bash Benchmarks/motions.sh "$out/Compare"
swift test --filter compareMotion
swift test -c release --filter compareMotion
bash Benchmarks/blend.sh "$sdk" "$out"
FK_CLIP=1 FK_DYNAMICS=1 FK_120HZ=1 FK_REQUIRE_OFFLINE=1 \
  bash Benchmarks/profile.sh "$out/Compare" "$FK_KEI" "$FK_RESOURCES"/*/*.model3.json > .build/clip.log
python3 Benchmarks/resources.py .build/clip.log
```

Omit the Kei argument to profile.sh if unavailable. Use only models with motion and physics for this profile.
