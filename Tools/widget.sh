#!/bin/bash
set -euo pipefail
ext="$1"
arch="$(uname -m)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
printf '%s\n' "$PWD/Sources/Almanac.swift" "$PWD/Widgets/LeafWidget.swift" > "$tmp/sources"
printf '%s\n' "$tmp/intent.swiftconstvalues" > "$tmp/values"
echo '["AppIntent","AppEntity","AppEnum","EntityQuery","AppShortcutsProvider","AppShortcutProviding","WidgetConfigurationIntent","AppIntentsPackage","AppIntentsProvider","DynamicOptionsProvider"]' > "$tmp/protocols"
xcrun swiftc -swift-version 5 -target "$arch-apple-macos14.0" -O -whole-module-optimization -application-extension -parse-as-library \
   -module-name LeafWidget -Xfrontend -const-gather-protocols-file -Xfrontend "$tmp/protocols" \
   -emit-const-values-path "$tmp/intent.swiftconstvalues" \
   "$PWD/Sources/Almanac.swift" "$PWD/Widgets/LeafWidget.swift" -o "$ext/MacOS/LeafWidget"
xcrun appintentsmetadataprocessor --output "$ext/Resources" --toolchain-dir "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain" \
   --module-name LeafWidget --sdk-root "$(xcrun --show-sdk-path)" --xcode-version "$(xcodebuild -version | awk 'NR==2 {print $NF}')" \
   --platform-family macOS --deployment-target 14.0 --target-triple "$arch-apple-macos14.0" --source-file-list "$tmp/sources" \
   --swift-const-vals-list "$tmp/values" --force
