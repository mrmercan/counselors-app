#!/bin/bash
set -e

APP_NAME="Counselors"
BUNDLE_NAME="CounselorsApp"
APP_DIR="$BUNDLE_NAME.app"
DMG_NAME="Counselors.dmg"
VERSION="${1:-1.0.0}"
DMG_FINAL="Counselors-v${VERSION}.dmg"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
STAGING_DIR="$PROJECT_DIR/.dmg-staging"

cd "$PROJECT_DIR"

# Step 1: Build the app
echo "Building $APP_NAME..."
bash build.sh

# Step 2: Create staging directory
echo "Creating DMG..."
rm -rf "$STAGING_DIR"
mkdir -p "$STAGING_DIR"

# Copy app to staging and strip quarantine attributes
cp -R "$APP_DIR" "$STAGING_DIR/"
xattr -cr "$STAGING_DIR/$APP_DIR"

# Create Applications symlink
ln -s /Applications "$STAGING_DIR/Applications"

# Step 3: Create DMG
rm -f "$DMG_FINAL"
hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_FINAL"

# Cleanup
rm -rf "$STAGING_DIR"

echo ""
echo "DMG created: $PROJECT_DIR/$DMG_FINAL"
echo "Size: $(du -h "$DMG_FINAL" | cut -f1)"
