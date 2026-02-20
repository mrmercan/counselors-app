#!/bin/bash
set -e

APP_NAME="Counselors"
BUNDLE_NAME="CounselorsApp"
APP_DIR="$BUNDLE_NAME.app"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR=".build/arm64-apple-macosx/release"

echo "Building $APP_NAME..."
cd "$PROJECT_DIR"
swift build -c release 2>&1

echo "Assembling app bundle..."
rm -rf "$APP_DIR/Contents/MacOS/$BUNDLE_NAME"
rm -rf "$APP_DIR/Contents/Resources/${BUNDLE_NAME}_${BUNDLE_NAME}.bundle"
rm -rf "$APP_DIR/Contents/Resources/LucideIcons_LucideIcons.bundle"

cp "$BUILD_DIR/$BUNDLE_NAME" "$APP_DIR/Contents/MacOS/$BUNDLE_NAME"

# Copy app resource bundle
if [ -d "$BUILD_DIR/${BUNDLE_NAME}_${BUNDLE_NAME}.bundle" ]; then
    cp -R "$BUILD_DIR/${BUNDLE_NAME}_${BUNDLE_NAME}.bundle" "$APP_DIR/Contents/Resources/"
fi

# Copy LucideIcons resource bundle
if [ -d "$BUILD_DIR/LucideIcons_LucideIcons.bundle" ]; then
    cp -R "$BUILD_DIR/LucideIcons_LucideIcons.bundle" "$APP_DIR/Contents/Resources/"
fi

echo ""
echo "Build complete! App is at: $PROJECT_DIR/$APP_DIR"
echo "You can run it with: open $APP_DIR"
