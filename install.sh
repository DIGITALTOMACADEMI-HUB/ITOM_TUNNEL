#!/bin/bash
# TOM_TUNNEL Installer
# Clean, non-obfuscated installer by DIGITALTOMACADEMI

set -e

clear
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "           TOM_TUNNEL INSTALLER"
echo "        by DIGITALTOMACADEMI"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Check root
if [ "$(id -u)" -ne 0 ]; then
    echo "Error: This script must be run as root."
    exit 1
fi

# Check OS
source /etc/os-release
case "$ID" in
    ubuntu|debian) ;;
    *)
        echo "Error: Only Debian and Ubuntu are supported."
        exit 1
        ;;
esac

# Check architecture
ARCH=$(uname -m)
case "$ARCH" in
    x86_64|aarch64) ;;
    *)
        echo "Error: Unsupported architecture: $ARCH (only x86_64 and ARM64)"
        exit 1
        ;;
esac

echo "System check passed: $ID $VERSION_ID ($ARCH)"
echo ""

# Download and run the main script
REPO_URL="https://raw.githubusercontent.com/DIGITALTOMACADEMI-HUB/ITOM_TUNNEL/main/tom_tunnel.sh"
TEMP_SCRIPT="/tmp/tom_tunnel.sh"

echo "Downloading TOM_TUNNEL from GitHub..."
if command -v curl >/dev/null 2>&1; then
    curl -fsSL -o "$TEMP_SCRIPT" "$REPO_URL" || {
        echo "Failed to download script. Trying wget..."
        wget -qO "$TEMP_SCRIPT" "$REPO_URL" || { echo "Download failed."; exit 1; }
    }
else
    wget -qO "$TEMP_SCRIPT" "$REPO_URL" || { echo "Download failed."; exit 1; }
fi

chmod +x "$TEMP_SCRIPT"
echo "Starting installation..."
echo ""
bash "$TEMP_SCRIPT"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Installation process finished."
echo "Type 'menu' to access the TOM_TUNNEL panel."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
