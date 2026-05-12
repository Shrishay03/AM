#!/usr/bin/env bash
# Build release APK for PlasterPro
# Usage: ./build_apk.sh

set -e

echo ""
echo "╔══════════════════════════════════════╗"
echo "║      PlasterPro APK Builder          ║"
echo "╚══════════════════════════════════════╝"
echo ""

# Check for signing key
if [ ! -f "android/release-keystore.jks" ]; then
  echo "⚠️  No keystore found. Creating a debug-signed release APK."
  echo "   For Play Store, generate a keystore first:"
  echo "   keytool -genkey -v -keystore android/release-keystore.jks \\"
  echo "     -alias plasterpro -keyalg RSA -keysize 2048 -validity 10000"
  echo ""
  BUILD_TYPE="--debug"
  OUT_DIR="build/app/outputs/flutter-apk/app-debug.apk"
else
  BUILD_TYPE="--release"
  OUT_DIR="build/app/outputs/flutter-apk/app-release.apk"
fi

echo "🏗️  Running flutter pub get..."
flutter pub get

echo "🏗️  Building APK ($BUILD_TYPE)..."
flutter build apk $BUILD_TYPE --target-platform android-arm,android-arm64,android-x64

echo ""
echo "✅  APK built successfully!"
echo "📁  Location: $OUT_DIR"
echo ""
echo "📲  Install on connected device:"
echo "    adb install $OUT_DIR"
echo ""
