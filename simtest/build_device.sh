#!/bin/bash
set -euo pipefail
SRC="$HOME/zzz408-ios-build/ios-native"
OUT=/tmp/p408dev
rm -rf "$OUT"
mkdir -p "$OUT/ZzzWidget.appex"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
xcrun swiftc -target arm64-apple-ios15.0 -sdk "$SDK" -parse-as-library -O \
  -module-name ZzzWidget -application-extension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -Xlinker -rpath -Xlinker @executable_path/Frameworks \
  -Xlinker -rpath -Xlinker @executable_path/../../Frameworks \
  -o "$OUT/ZzzWidget.appex/ZzzWidget" \
  "$SRC/P408Widget.swift" "$SRC/P408WidgetIntent.swift" "$SRC/P408WidgetStore.swift" "$SRC/P408WidgetMQTT.swift" \
  -framework WidgetKit -framework SwiftUI -framework AppIntents -framework UIKit -framework Foundation
cp "$SRC/WidgetInfo.plist" "$OUT/ZzzWidget.appex/Info.plist"
cp "$SRC/p408_widget_car.png" "$OUT/ZzzWidget.appex/p408_widget_car.png"
file "$OUT/ZzzWidget.appex/ZzzWidget"
otool -l "$OUT/ZzzWidget.appex/ZzzWidget" | grep -A4 LC_BUILD_VERSION | head -6
echo BUILT:$OUT
