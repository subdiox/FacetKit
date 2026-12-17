# Verification

Run from the package directory. The environment variables enable the local model tests. Leave FK_KEI unset if that model is unavailable.

```sh
export FK_RESOURCES=/path/to/CubismNativeSamples/Samples/Resources
export FK_KEI=/path/to/kei_vowels_pro.model3.json
bash Scripts/verify.sh
bash Scripts/simulator.sh "$FK_RESOURCES/Hiyori" 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0'
bash Scripts/source-archive.sh
```

The simulator test stages a temporary copy of Hiyori under the ignored build directory. Select an installed simulator on your Mac. The source archive excludes Vendor, build products and local assets.

See [motion and blend checks](Parity.md), [physics traces](Physics.md#reproduction) and [rendering benchmarks](Performance.md#reproduction) for the separate Native Framework comparisons.

[All guides](../README.md#documentation)
