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
flutter build macos --dart-define-from-file .env

echo "- Checking the ad-hoc signature:"
codesign --verify --deep --strict --verbose=2 "$app_path"
codesign --display --verbose=2 "$app_path" 2>&1 | grep -E "Signature|TeamIdentifier"

echo "- Creating DMG:"
cd "./dmg-creator"
rm -f "$dmg_name"
appdmg ./config.json "$dmg_name"

echo "- Copy to root:"
cp "./$dmg_name" "../"
