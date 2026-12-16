#!/bin/sh
# Builds Mostaqem.app and packs it into mostaqem-macos.dmg.
#
# Signing is ad-hoc for now: Xcode signs the app with the "-" identity
# (CODE_SIGN_IDENTITY[sdk=macosx*] in Runner.xcodeproj), so it runs on Apple
# Silicon, but Gatekeeper warns on first launch (right-click > Open, or
# System Settings > Privacy & Security > Open Anyway).
#
# With an Apple Developer account later: import the Developer ID certificate
# into a keychain in CI, then re-sign the app and the DMG here with
#   codesign --force --deep --options runtime \
#     --entitlements macos/Runner/Release.entitlements \
#     --sign "Developer ID Application: <name> (<team id>)" "$app_path"
# and notarize the DMG with `xcrun notarytool submit --wait` and
# `xcrun stapler staple`.
set -e

app_path="build/macos/Build/Products/Release/Mostaqem.app"
dmg_name="mostaqem-macos.dmg"

echo "- Building macOS app:"
# CI sets APP_VERSION from the tag; locally pubspec.yaml's version is used.
flutter build macos ${APP_VERSION:+--build-name "$APP_VERSION"} --dart-define-from-file .env

# launch_at_startup embeds LaunchAtLoginHelper.app, whose signature no longer
# matches its Info.plist after the build. Re-sign ad-hoc from the inside out:
# nested code first (keeping its own entitlements), then the app itself with
# ours. No --deep: it would stamp the app's entitlements onto the helper.
echo "- Re-signing ad-hoc:"
find "$app_path/Contents" -depth \
  \( -name "*.app" -o -name "*.framework" -o -name "*.dylib" -o -name "*.xpc" \) \
  -exec codesign --force --sign - --preserve-metadata=entitlements,flags {} \;
codesign --force --sign - --options runtime \
  --entitlements macos/Runner/Release.entitlements "$app_path"

echo "- Checking the ad-hoc signature:"
codesign --verify --deep --strict --verbose=2 "$app_path"
codesign --display --verbose=2 "$app_path" 2>&1 | grep -E "Signature|TeamIdentifier"

echo "- Creating DMG:"
cd "./dmg-creator"
rm -f "$dmg_name"
appdmg ./config.json "$dmg_name"

echo "- Copy to root:"
cp "./$dmg_name" "../"
