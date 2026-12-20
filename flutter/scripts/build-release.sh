#!/usr/bin/env bash
# Builds and verifies every store artifact for the current pubspec version,
# then copies them into releases/.
#   ./scripts/build-release.sh            # Android + iOS + macOS + web zip
#   SKIP_MACOS=1 ./scripts/build-release.sh
set -euo pipefail

cd "$(dirname "$0")/.."
APP=paperclip
VERSION=$(sed -n 's/^version: \([^+]*\).*/\1/p' pubspec.yaml)
OUT=releases
mkdir -p "$OUT"

fail() { echo "ERROR: $*" >&2; exit 1; }

[[ -f android/key.properties ]] || fail "android/key.properties missing; release would not be signed."

flutter clean
flutter pub get
flutter analyze
flutter test

flutter build appbundle --release
AAB=build/app/outputs/bundle/release/app-release.aab
SIGNER=$(keytool -printcert -jarfile "$AAB" | sed -n 's/^Owner: //p' | head -1)
[[ -n "$SIGNER" ]] || fail "AAB is not signed."
[[ "$SIGNER" == *"Android Debug"* ]] && fail "AAB is debug-signed."
cp "$AAB" "$OUT/$APP-$VERSION-release.aab"

flutter build ipa --release --export-options-plist=ios/ExportOptionsAppStore.plist
IPA=$(ls build/ios/ipa/*.ipa | head -1)
rm -rf /tmp/${APP}_ipacheck && unzip -q -o "$IPA" -d /tmp/${APP}_ipacheck
IPA_SIGNING=$(codesign -dvv /tmp/${APP}_ipacheck/Payload/Runner.app 2>&1 || true)
[[ "$IPA_SIGNING" == *"Authority=Apple Distribution"* ]] || fail "IPA is not signed with Apple Distribution."
cp "$IPA" "$OUT/$APP-$VERSION-appstore.ipa"

if [[ "${SKIP_MACOS:-0}" != "1" ]]; then
  flutter build macos --release
  (cd build/macos/Build/Products/Release && ditto -c -k --keepParent Paperclip.app "../../../../../$OUT/$APP-$VERSION-macos.zip")
fi

flutter build web --release --base-href=/paperclip/app/
(cd build/web && zip -qr "../../$OUT/$APP-$VERSION-web.zip" .)

echo "Artifacts in $OUT/:"
ls -la "$OUT" | grep "$VERSION"
