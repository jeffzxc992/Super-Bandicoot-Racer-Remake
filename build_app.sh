#!/usr/bin/env bash
# Build a distributable .app bundle for CTR-Mac-Custom.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Super Bandicoot Racer Remake"
BUNDLE_ID="com.superbandicoot.racer"
VERSION="1.0.0"

echo "Building (release)..."
swift build -c release 2>&1 | tail -3

APP_DIR="dist/${APP_NAME}.app"
rm -rf "dist"
mkdir -p "${APP_DIR}/Contents/MacOS" "${APP_DIR}/Contents/Resources"

# Copy executable
cp ".build/release/ctrmac" "${APP_DIR}/Contents/MacOS/ctrmac"
chmod +x "${APP_DIR}/Contents/MacOS/ctrmac"

# Copy resource bundle (keep the .bundle directory for Bundle.module)
if [ -d ".build/release/ctrmac_ctrmac.bundle" ]; then
    cp -r ".build/release/ctrmac_ctrmac.bundle" "${APP_DIR}/Contents/Resources/"
fi

# Copy app icon
if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"
elif [ -f "/tmp/AppIcon.icns" ]; then
    cp "/tmp/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"
fi

# Info.plist
cat > "${APP_DIR}/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>${APP_NAME}</string>
  <key>CFBundleDisplayName</key><string>CTR-Online on Mac — Custom</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleVersion</key><string>${VERSION}</string>
  <key>CFBundleShortVersionString</key><string>${VERSION}</string>
  <key>CFBundleExecutable</key><string>ctrmac</string>
  <key>LSMinimumSystemVersion</key><string>26.0</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.games</string>
</dict>
</plist>
EOF

echo "Built: ${APP_DIR}"
echo "Run with: open ${APP_DIR}"

# Create DMG with Applications link
DMG_NAME="${APP_NAME}.dmg"
STAGE="dist/dmg_stage"
rm -rf "$STAGE" && mkdir -p "$STAGE"
cp -r "${APP_DIR}" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
rm -f "dist/${DMG_NAME}"
hdiutil create -volname "${APP_NAME}" -srcfolder "$STAGE" -ov -format UDZO "dist/${DMG_NAME}" >/dev/null
rm -rf "$STAGE"
echo "Built dist/${DMG_NAME} ($(du -h "dist/${DMG_NAME}" | cut -f1))"