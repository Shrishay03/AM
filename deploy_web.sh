#!/usr/bin/env bash
# Build and deploy web version to Firebase Hosting
# Usage: ./deploy_web.sh

set -e

echo ""
echo "╔══════════════════════════════════════╗"
echo "║     PlasterPro Web Deployer          ║"
echo "╚══════════════════════════════════════╝"
echo ""

# Check Firebase CLI
if ! command -v firebase &> /dev/null; then
  echo "❌  Firebase CLI not found."
  echo "   Install: npm install -g firebase-tools"
  exit 1
fi

echo "🏗️  Building Flutter web..."
flutter build web --release

echo "🚀  Deploying to Firebase Hosting..."
firebase deploy --only hosting

echo ""
echo "✅  Deployment complete!"
echo "🌐  Your app is live at the URL shown above."
