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
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

rm -rf "$APP_DIR/Contents/MacOS/$BUNDLE_NAME"
rm -rf "$APP_DIR/Contents/Resources/${BUNDLE_NAME}_${BUNDLE_NAME}.bundle"
rm -rf "$APP_DIR/Contents/Resources/LucideIcons_LucideIcons.bundle"

cp "$BUILD_DIR/$BUNDLE_NAME" "$APP_DIR/Contents/MacOS/$BUNDLE_NAME"
cp "$PROJECT_DIR/Info.plist" "$APP_DIR/Contents/Info.plist"

# Generate app icon
if [ -f "$PROJECT_DIR/icon.png" ]; then
    ICONSET="$PROJECT_DIR/icon.iconset"
    rm -rf "$ICONSET"
    mkdir -p "$ICONSET"
    sips -z 16 16 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_16x16.png" > /dev/null 2>&1
    sips -z 32 32 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_16x16@2x.png" > /dev/null 2>&1
    sips -z 32 32 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_32x32.png" > /dev/null 2>&1
    sips -z 64 64 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_32x32@2x.png" > /dev/null 2>&1
    sips -z 128 128 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_128x128.png" > /dev/null 2>&1
    sips -z 256 256 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_128x128@2x.png" > /dev/null 2>&1
    sips -z 256 256 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_256x256.png" > /dev/null 2>&1
    sips -z 512 512 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_256x256@2x.png" > /dev/null 2>&1
    sips -z 512 512 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_512x512.png" > /dev/null 2>&1
    sips -z 1024 1024 "$PROJECT_DIR/icon.png" --out "$ICONSET/icon_512x512@2x.png" > /dev/null 2>&1
    iconutil -c icns "$ICONSET" -o "$APP_DIR/Contents/Resources/AppIcon.icns"
    rm -rf "$ICONSET"
fi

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
