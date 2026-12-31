#!/bin/bash
set -euo pipefail
ROOT="$HOME/zzz408-ios-build"
SRC="${SRC:-$ROOT/ios-native}"
WORK=/tmp/p408sim
DEV="iPhone 16 Pro"
SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"
TARGET="x86_64-apple-ios18.1-simulator"
rm -rf "$WORK"
mkdir -p "$WORK/Host.app/PlugIns" "$WORK/Widget.appex"
echo "== compile host =="
xcrun swiftc -target "$TARGET" -sdk "$SDK" -parse-as-library -O \
  -o "$WORK/Host.app/Host" "$(dirname "$0")/Host.swift" \
  -framework SwiftUI -framework UIKit
cat > "$WORK/Host.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>zh_CN</string>
<key>CFBundleDisplayName</key><string>P408Sim</string>
<key>CFBundleExecutable</key><string>Host</string>
<key>CFBundleIdentifier</key><string>com.p408.simhost</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleName</key><string>P408Sim</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>15.0</string>
<key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>
<key>LSRequiresIPhoneOS</key><true/>
<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
<key>UILaunchScreen</key><dict/>
</dict></plist>
PLIST
echo "== compile widget =="
if [ "${MODE:-p408}" = "hello" ]; then
xcrun swiftc -target "$TARGET" -sdk "$SDK" -parse-as-library -O \
  -module-name ZzzWidget -application-extension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -Xlinker -rpath -Xlinker @executable_path/Frameworks -Xlinker -rpath -Xlinker @executable_path/../../Frameworks \
  -o "$WORK/Widget.appex/ZzzWidget" \
  "$(dirname "$0")/HelloWidget.swift" \
  -framework WidgetKit -framework SwiftUI -framework UIKit -framework Foundation
else
xcrun swiftc -target "$TARGET" -sdk "$SDK" -parse-as-library -O \
  -module-name ZzzWidget -application-extension \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -Xlinker -rpath -Xlinker @executable_path/Frameworks -Xlinker -rpath -Xlinker @executable_path/../../Frameworks \
  -o "$WORK/Widget.appex/ZzzWidget" \
  "$SRC/P408Widget.swift" "$SRC/P408WidgetIntent.swift" "$SRC/P408WidgetStore.swift" "$SRC/P408WidgetMQTT.swift" \
  -framework WidgetKit -framework SwiftUI -framework AppIntents -framework UIKit -framework Foundation
fi
cp "$SRC/WidgetInfo.plist" "$WORK/Widget.appex/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.p408.simhost.widget" "$WORK/Widget.appex/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleSupportedPlatforms:0 iPhoneSimulator" "$WORK/Widget.appex/Info.plist"
/usr/libexec/PlistBuddy -c "Set :DTPlatformName iphonesimulator" "$WORK/Widget.appex/Info.plist" || true
/usr/libexec/PlistBuddy -c "Set :MinimumOSVersion 15.0" "$WORK/Widget.appex/Info.plist"
cp "$SRC/p408_widget_car.png" "$WORK/Widget.appex/p408_widget_car.png"
cp "$WORK/Widget.appex/Info.plist" "$WORK/Widget.appex/Info.plist.tmp"
mv "$WORK/Widget.appex/Info.plist.tmp" "$WORK/Widget.appex/Info.plist"
cat > "$WORK/ent.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>com.apple.security.application-groups</key><array><string>group.com.p408.remote</string></array>
</dict></plist>
PLIST
cp -R "$WORK/Widget.appex" "$WORK/Host.app/PlugIns/Widget.appex"
codesign --force --sign - --timestamp=none --entitlements "$WORK/ent.plist" "$WORK/Host.app/PlugIns/Widget.appex" >/dev/null 2>&1 || codesign --force --sign - --timestamp=none "$WORK/Host.app/PlugIns/Widget.appex"
codesign --force --sign - --timestamp=none --entitlements "$WORK/ent.plist" "$WORK/Host.app" >/dev/null 2>&1 || codesign --force --sign - --timestamp=none "$WORK/Host.app"
echo "== boot simulator =="
xcrun simctl boot "$DEV" 2>/dev/null || true
open -a Simulator
xcrun simctl bootstatus "$DEV" -b
echo "== install =="
xcrun simctl uninstall "$DEV" com.p408.simhost 2>/dev/null || true
xcrun simctl install "$DEV" "$WORK/Host.app"
xcrun simctl launch "$DEV" com.p408.simhost
sleep 2
xcrun simctl io "$DEV" screenshot "$WORK/home.png"
echo "== done: $WORK =="
