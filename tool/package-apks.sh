#!/usr/bin/env bash
# Run on Android CI after Flutter dependencies have been resolved.
set -euo pipefail
out=build/app/outputs/flutter-apk
mkdir -p dist
flutter build apk --release
cp "$out/app-release.apk" dist/Vinandi-universal.apk
flutter build apk --release --split-per-abi
for arch in armeabi-v7a arm64-v8a x86_64; do
  cp "$out/app-$arch-release.apk" "dist/Vinandi-$arch.apk"
done

signer=$(find "$ANDROID_HOME/build-tools" -name apksigner | sort -V | tail -1)
cd dist
for apk in Vinandi-*.apk; do
  "$signer" verify --print-certs "$apk" > "$RUNNER_TEMP/signature.txt"
  if [[ "${VINANDI_REQUIRE_PRODUCTION_SIGNING:-}" == true ]]; then
    if grep -qi 'CN=Android Debug' "$RUNNER_TEMP/signature.txt"; then
      echo "::error::Refusing to publish a debug-signed APK"
      exit 1
    fi
  fi
done
sha256sum Vinandi-*.apk > SHA256SUMS
sha256sum --check SHA256SUMS
