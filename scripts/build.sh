#!/bin/zsh
# Builds couchview.app. Needs only Apple's Command Line Tools.
#   scripts/build.sh            → build/couchview.app
#   scripts/build.sh --install  → also copies it to /Applications
# How and why: notes/601-couchview-as-a-mac-app.md
set -euo pipefail
cd "${0:A:h}/.."

APP="build/couchview.app"
echo "› Compiling (release)…"
swift build -c release --product couchview 2>&1 | grep -E "error|warning: |Compiling couchview|Build complete" || true
BIN="$(swift build -c release --show-bin-path)/couchview"
[[ -x "$BIN" ]] || { echo "Build failed"; exit 1; }

echo "› Assembling bundle…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/couchview"
cp -R web "$APP/Contents/Resources/web"
VERSION=$(cat VERSION 2>/dev/null || echo 0.1.0)
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>couchview</string>
  <key>CFBundleDisplayName</key><string>couchview</string>
  <key>CFBundleIdentifier</key><string>com.nitinburra.couchview</string>
  <key>CFBundleExecutable</key><string>couchview</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>MIT licence</string>
  <key>NSScreenCaptureUsageDescription</key><string>couchview streams this screen to your iPhone over your own Wi-Fi. Nothing leaves your network.</string>
</dict>
</plist>
PLIST

DIR="$HOME/Library/Application Support/couchview-build"
KC="$DIR/signing.keychain-db"
if [[ -f "$KC" && -f "$DIR/keychain-password" ]]; then
  echo "› Signing with the stable local identity…"
  security unlock-keychain -p "$(cat "$DIR/keychain-password")" "$KC"
  HASH=$(security find-identity -v -p codesigning "$KC" | awk '/couchview local code signing/ {print $2; exit}')
  codesign --force --options runtime --timestamp=none --sign "$HASH" --keychain "$KC" "$APP"
  STABLE=1
else
  echo "› Signing ad-hoc (run scripts/make-signing-identity.sh once to keep permissions across rebuilds)…"
  codesign --force --sign - "$APP"
  STABLE=0
fi
codesign --verify --strict "$APP" && echo "  signature ok: $(codesign -dr - "$APP" 2>&1 | sed -n 's/^designated => //p')"

if [[ "${1:-}" == "--install" ]]; then
  echo "› Installing to /Applications…"
  rm -rf "/Applications/couchview.app"
  cp -R "$APP" "/Applications/couchview.app"
  echo "✓ Installed: /Applications/couchview.app"
  if [[ $STABLE == 0 ]]; then
    echo
    echo "⚠︎  Ad-hoc signature: macOS forgets Screen Recording and Accessibility on every"
    echo "   rebuild. Remove the stale couchview entries in Privacy & Security and add it again —"
    echo "   or run scripts/make-signing-identity.sh once so this stops happening."
  fi
else
  echo "✓ Built: $PWD/$APP"
fi
