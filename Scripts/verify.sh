#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
flags=(-Xswiftc -warnings-as-errors -Xswiftc -strict-concurrency=complete -Xcxx -Werror)
swift test "${flags[@]}"
swift build -c release "${flags[@]}"
for platform in iOS 'iOS Simulator';do
 xcodebuild -quiet -scheme FacetKit -configuration Release -destination "generic/platform=$platform" -derivedDataPath .build/Apple CODE_SIGNING_ALLOWED=NO SWIFT_VERSION=6 SWIFT_STRICT_CONCURRENCY=complete SWIFT_TREAT_WARNINGS_AS_ERRORS=YES GCC_TREAT_WARNINGS_AS_ERRORS=YES build
done
