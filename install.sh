#!/bin/bash
set -e

# ─── Config ──────────────────────────────────────────────
APP_NAME="Scrpy"
BUNDLE_NAME="${APP_NAME}.app"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="${PROJECT_DIR}/.build/release"
APP_DIR="${PROJECT_DIR}/${BUNDLE_NAME}"
INSTALL_DIR="$HOME/Applications"

echo "🔨 Building scrpy (release)..."
cd "$PROJECT_DIR"
swift build -c release 2>&1

echo "📦 Creating app bundle..."
# Clean previous bundle
rm -rf "$APP_DIR"

# Create bundle structure
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"

# Copy binary
cp "${BUILD_DIR}/scrpy" "${APP_DIR}/Contents/MacOS/scrpy"

# Copy Info.plist
cp "${PROJECT_DIR}/Resources/Info.plist" "${APP_DIR}/Contents/Info.plist"

# Generate .icns from PNG if sips is available
ICON_PNG="${PROJECT_DIR}/Resources/AppIcon.png"
if [ -f "$ICON_PNG" ]; then
    echo "🎨 Generating app icon..."
    ICONSET_DIR="${PROJECT_DIR}/.build/AppIcon.iconset"
    mkdir -p "$ICONSET_DIR"

    sips -z 16 16     "$ICON_PNG" --out "${ICONSET_DIR}/icon_16x16.png"      > /dev/null 2>&1
    sips -z 32 32     "$ICON_PNG" --out "${ICONSET_DIR}/icon_16x16@2x.png"   > /dev/null 2>&1
    sips -z 32 32     "$ICON_PNG" --out "${ICONSET_DIR}/icon_32x32.png"      > /dev/null 2>&1
    sips -z 64 64     "$ICON_PNG" --out "${ICONSET_DIR}/icon_32x32@2x.png"   > /dev/null 2>&1
    sips -z 128 128   "$ICON_PNG" --out "${ICONSET_DIR}/icon_128x128.png"    > /dev/null 2>&1
    sips -z 256 256   "$ICON_PNG" --out "${ICONSET_DIR}/icon_128x128@2x.png" > /dev/null 2>&1
    sips -z 256 256   "$ICON_PNG" --out "${ICONSET_DIR}/icon_256x256.png"    > /dev/null 2>&1
    sips -z 512 512   "$ICON_PNG" --out "${ICONSET_DIR}/icon_256x256@2x.png" > /dev/null 2>&1
    sips -z 512 512   "$ICON_PNG" --out "${ICONSET_DIR}/icon_512x512.png"    > /dev/null 2>&1
    sips -z 1024 1024 "$ICON_PNG" --out "${ICONSET_DIR}/icon_512x512@2x.png" > /dev/null 2>&1

    iconutil -c icns "$ICONSET_DIR" -o "${APP_DIR}/Contents/Resources/AppIcon.icns" 2>/dev/null || echo "  ⚠ iconutil failed, app will use default icon"
    rm -rf "$ICONSET_DIR"
else
    echo "  ⚠ No AppIcon.png found, using default icon"
fi

# Install to ~/Applications
echo "📲 Installing to ${INSTALL_DIR}..."
mkdir -p "$INSTALL_DIR"
rm -rf "${INSTALL_DIR}/${BUNDLE_NAME}"
cp -R "$APP_DIR" "${INSTALL_DIR}/${BUNDLE_NAME}"

# Create Desktop alias (Finder alias preserves the app icon)
DESKTOP_LINK="$HOME/Desktop/${BUNDLE_NAME}"
rm -f "$DESKTOP_LINK" 2>/dev/null || true
osascript -e "
    tell application \"Finder\"
        make alias file to (POSIX file \"${INSTALL_DIR}/${BUNDLE_NAME}\" as alias) at (POSIX file \"$HOME/Desktop\" as alias)
    end tell
" > /dev/null 2>&1 && echo "🖥 Desktop shortcut created (with icon)" || {
    # Fallback to symlink if osascript fails
    ln -sf "${INSTALL_DIR}/${BUNDLE_NAME}" "$DESKTOP_LINK"
    echo "🖥 Desktop shortcut created (symlink fallback)"
}

echo ""
echo "✅ ${APP_NAME} installed successfully!"
echo "   App:     ${INSTALL_DIR}/${BUNDLE_NAME}"
echo "   Desktop: ${DESKTOP_LINK}"
echo ""
echo "   Double-click Scrpy on your Desktop to launch!"
