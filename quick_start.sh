#!/usr/bin/env bash
# PlasterPro Quick Start Script
# Run: chmod +x quick_start.sh && ./quick_start.sh

set -e

echo ""
echo "╔══════════════════════════════════════╗"
echo "║       PlasterPro Quick Start         ║"
echo "╚══════════════════════════════════════╝"
echo ""

# Check Flutter
if ! command -v flutter &> /dev/null; then
  echo "❌  Flutter not found. Install from https://docs.flutter.dev/get-started/install"
  exit 1
fi
echo "✅  Flutter found: $(flutter --version | head -1)"

# Get packages
echo ""
echo "📦  Getting packages..."
flutter pub get

# Run build_runner for Hive adapters
echo ""
echo "⚙️   Generating Hive adapters..."
flutter pub run build_runner build --delete-conflicting-outputs

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║  ⚠️  BEFORE RUNNING: Configure Firebase              ║"
echo "║                                                      ║"
echo "║  1. Run: flutterfire configure                      ║"
echo "║     (replaces lib/firebase_options.dart)            ║"
echo "║  2. Replace android/app/google-services.json        ║"
echo "║  See README.md → Firebase Setup for full guide      ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""

read -p "▶  Start app now? (skip Firebase check) [y/N] " -n 1 -r
echo ""
if [[ $REPLY =~ ^[Yy]$ ]]; then
  echo "🚀  Launching on available device..."
  flutter run
fi
