# Physics

`FacetAnimator.load(from:)` loads the physics file referenced by the model manifest. If `player.physics` is nil, check the Physics entry in FileReferences. The default scheduler advances the rig with the animator.

## Set initial conditions

Call this once after loading and setting your starting pose. Stabilization initializes the particles from the current model parameters.

```swift
import FacetKit

@MainActor
func preparePhysics(for player: FacetAnimator) {
    guard let rig = player.physics else { return }
    rig.wind = SIMD2<Float>(0.08, -0.03)
    rig.gravity = SIMD2<Float>(0, -1)
    rig.stabilize(player.model)
}
```

Use `rig.reset()` to clear simulation state. Inspect `rig.chainCount` and `rig.strand(at:)` to debug inputs, outputs and particle positions. When managing the rig manually, disable the animator’s physics stage to avoid stepping it twice.

## Physics verification

The local comparison uses Native Framework 5-r.5 as a reference in a separate executable. FacetKit only links to Core. On Apple M4 Pro, 9 models plus one modified configuration × 2 scenarios × 361 samples gave **7,220 model frames**. The test compares all parameter values as Float after each update and rejects nonfinite differences. The largest absolute error was zero.

The first scenario starts with stabilization. Following frames use 120 steps at 60 Hz, 120 at 120 Hz and 120 alternating 24 and 90 Hz. The second starts without stabilization, sets wind to (0.08, −0.03) and gravity to (0.13, −1), and substitutes deltas of 0, 5.1 and 0.28 seconds at frames 99, 177 and 300. The generator supplies deterministic sinusoidal values across each parameter range and records inputs and reference outputs in index order. The fixtures are Haru, Hiyori, Mao, Mark, Natori, Ren, Rice, Wanko and kei_vowels_pro.

A generated Hiyori variant uses 37 Hz, 53% weights, and X and Y outputs on the first two strands. The initial maximum error here was 0.53. Native 5-r.5 assigns the JSON Scale to the angle channel, leaving translation scale at zero. The compatibility calculation follows that behavior.

The previous implementation reached a maximum error of 34.674046 on Hiyori in the first scenario. Matching the step size, initial force equilibrium and previous/current sample timing fixed most of the difference. Remaining differences depended on single-precision decimal parsing, fused arithmetic, and paired sine and cosine evaluation. The second coordinate of the rotation uses the updated first coordinate to match this SDK revision. These details matter for long pendulum chains.

These checks compare parameter output. They do not certify all possible input curves, custom translational output scales, invalid or degenerate particles, nonstandard IDs, internal particle values, repeated stabilization on a running rig, different hardware or future SDK revisions. The engine uses finite fallback vectors at zero length and rejects FPS above 1000.

## Reproduction

Prepare the package and compile Compare as described in [Performance](Performance.md). Run from the package directory. Use a new trace directory for each set of fixtures. The generated binary files contain native-endian floats and stay local.

```sh
export FK_TRACES="$(mktemp -d "$PWD/.build/traces.XXXXXXXX")"
python3 Benchmarks/variant.py "$FK_RESOURCES/Hiyori" "$FK_TRACES"
bash Benchmarks/traces.sh "$out/Compare" "$FK_TRACES" "$FK_TRACES/Variant/Variant.model3.json" "$FK_KEI" "$FK_RESOURCES"/*/*.model3.json
swift test --filter comparePhysics
swift test -c release --filter comparePhysics
```

[All guides](../README.md#documentation)
