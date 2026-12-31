#!/bin/bash
# CaizLink Installer
# Automatically detects your Linux distribution and installs the latest version.

set -euo pipefail

REPO="CaizWork/CaizLinks"
APP_NAME="CaizLink"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

info()    { echo -e "${GREEN}[✓]${NC} $1"; }
warn()    { echo -e "${YELLOW}[!]${NC} $1"; }
error()   { echo -e "${RED}[✗]${NC} $1"; exit 1; }

# Check architecture
ARCH=$(uname -m)
if [ "$ARCH" != "x86_64" ] && [ "$ARCH" != "amd64" ]; then
    error "CaizLink is currently only supported on x86_64/amd64 systems."
fi

# Detect package manager
if command -v apt-get &> /dev/null; then
    PKG_MANAGER="deb"
    info "Detected Debian/Ubuntu-based system."
elif command -v dnf &> /dev/null || command -v yum &> /dev/null; then
    PKG_MANAGER="rpm"
    info "Detected Fedora/RHEL-based system."
else
    PKG_MANAGER="appimage"
    info "Detected other Linux distribution. Using AppImage."
fi

# Get latest release info from GitHub API
info "Fetching latest release information..."
LATEST_RELEASE=$(curl -s "https://api.github.com/repos/$REPO/releases/latest")

if [ -z "$LATEST_RELEASE" ] || echo "$LATEST_RELEASE" | grep -q '"message": "Not Found"'; then
    error "Could not find the latest release. Please check: https://github.com/$REPO/releases"
fi

VERSION=$(echo "$LATEST_RELEASE" | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
info "Latest version: $VERSION"

# Determine download URL based on package manager
if [ "$PKG_MANAGER" = "deb" ]; then
    ASSET_NAME="Caiz_Links_${VERSION#v}_amd64.deb"
    DOWNLOAD_URL="https://github.com/$REPO/releases/download/$VERSION/$ASSET_NAME"
    info "Downloading .deb package..."
    curl -L --progress-bar -o "/tmp/$ASSET_NAME" "$DOWNLOAD_URL" || error "Download failed."
    
    info "Installing $APP_NAME..."
    sudo dpkg -i "/tmp/$ASSET_NAME" || sudo apt-get install -f -y
    
    rm -f "/tmp/$ASSET_NAME"
    info "$APP_NAME has been installed successfully!"
    info "You can launch it from your application menu or by running: caiz-links"

elif [ "$PKG_MANAGER" = "rpm" ]; then
    ASSET_NAME="Caiz_Links-${VERSION#v}-1.x86_64.rpm"
    DOWNLOAD_URL="https://github.com/$REPO/releases/download/$VERSION/$ASSET_NAME"
    info "Downloading .rpm package..."
    curl -L --progress-bar -o "/tmp/$ASSET_NAME" "$DOWNLOAD_URL" || error "Download failed."
    
    info "Installing $APP_NAME..."
    if command -v dnf &> /dev/null; then
        sudo dnf install -y "/tmp/$ASSET_NAME"
    else
        sudo yum install -y "/tmp/$ASSET_NAME"
    fi
    
    rm -f "/tmp/$ASSET_NAME"
    info "$APP_NAME has been installed successfully!"

else
    ASSET_NAME="Caiz_Links_${VERSION#v}_amd64.AppImage"
    DOWNLOAD_URL="https://github.com/$REPO/releases/download/$VERSION/$ASSET_NAME"
    
    INSTALL_DIR="$HOME/.local/bin"
    mkdir -p "$INSTALL_DIR"
    
    info "Downloading AppImage..."
    curl -L --progress-bar -o "$INSTALL_DIR/caizlink.AppImage" "$DOWNLOAD_URL" || error "Download failed."
    
    chmod +x "$INSTALL_DIR/caizlink.AppImage"
    
    # Create a .desktop file for the app menu
    DESKTOP_DIR="$HOME/.local/share/applications"
    mkdir -p "$DESKTOP_DIR"
    cat > "$DESKTOP_DIR/caizlink.desktop" <<EOF
[Desktop Entry]
Name=CaizLink
Exec=$INSTALL_DIR/caizlink.AppImage
Icon=caiz-links
Type=Application
Categories=Utility;
Terminal=false
EOF
    
    info "$APP_NAME has been installed to $INSTALL_DIR/caizlink.AppImage"
    info "You can launch it from your application menu or by running: caizlink.AppImage"
fi

echo ""
info "🎉 Enjoy CaizLink!"
info "Visit https://github.com/$REPO for updates and support."
