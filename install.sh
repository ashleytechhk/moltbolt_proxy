#!/usr/bin/env bash
set -euo pipefail

# Moltbot/Clawdbot Proxy Patch Installer
# Usage: ./install.sh [PROXY_URL] [moltbot|clawdbot]
#
# Example:
#   ./install.sh http://127.0.0.1:8888 clawdbot

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
DEFAULT_PROXY_URL="http://127.0.0.1:8888"
DEFAULT_PACKAGE="clawdbot"

# Parse arguments
PROXY_URL="${1:-$DEFAULT_PROXY_URL}"
PACKAGE="${2:-$DEFAULT_PACKAGE}"

echo -e "${BLUE}=== Moltbot/Clawdbot Proxy Patch Installer ===${NC}\n"

# Validate package name
if [[ "$PACKAGE" != "moltbot" && "$PACKAGE" != "clawdbot" ]]; then
    echo -e "${RED}Error: Package must be 'moltbot' or 'clawdbot'${NC}"
    exit 1
fi

# Check if package is installed
if ! command -v "$PACKAGE" &> /dev/null; then
    echo -e "${RED}Error: $PACKAGE is not installed${NC}"
    echo "Install it with: npm install -g $PACKAGE"
    exit 1
fi

echo -e "${GREEN}✓${NC} Found $PACKAGE: $(which $PACKAGE)"

# Find npm global prefix
NPM_PREFIX=$(npm prefix -g)
if [ -z "$NPM_PREFIX" ]; then
    echo -e "${RED}Error: Could not determine npm global prefix${NC}"
    exit 1
fi

echo -e "${GREEN}✓${NC} npm global prefix: $NPM_PREFIX"

# Determine entry.js path
ENTRY_JS="$NPM_PREFIX/lib/node_modules/$PACKAGE/dist/entry.js"

# Check if entry.js exists
if [ ! -f "$ENTRY_JS" ]; then
    echo -e "${RED}Error: Could not find entry.js at: $ENTRY_JS${NC}"
    exit 1
fi

echo -e "${GREEN}✓${NC} Found entry.js: $ENTRY_JS"
echo

# Check if already patched
if grep -q "HARDCODED PROXY SETUP" "$ENTRY_JS"; then
    echo -e "${YELLOW}Warning: entry.js appears to already be patched${NC}"
    read -p "Do you want to re-patch with new proxy URL? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Aborted."
        exit 0
    fi
    # Remove old patch
    echo "Removing old patch..."
    # Restore from backup if exists
    if [ -f "$ENTRY_JS.backup" ]; then
        sudo cp "$ENTRY_JS.backup" "$ENTRY_JS"
        echo -e "${GREEN}✓${NC} Restored from backup"
    else
        echo -e "${YELLOW}Warning: No backup found. Continuing anyway...${NC}"
    fi
fi

# Create backup
echo "Creating backup..."
if [ -f "$ENTRY_JS.backup" ]; then
    echo -e "${YELLOW}Backup already exists, skipping${NC}"
else
    sudo cp "$ENTRY_JS" "$ENTRY_JS.backup"
    echo -e "${GREEN}✓${NC} Backup created: $ENTRY_JS.backup"
fi

# Create patch
echo
echo "Applying proxy patch with URL: $PROXY_URL"

# Create temporary file with the patch
TEMP_PATCH=$(mktemp)
cat > "$TEMP_PATCH" << 'EOF'
// === HARDCODED PROXY SETUP ===
const PROXY_URL = "PROXY_URL_PLACEHOLDER";
const { ProxyAgent } = await import("undici");
const originalFetch = globalThis.fetch;
const proxyAgent = new ProxyAgent(PROXY_URL);
globalThis.fetch = function (input, init) {
    const options = init || {};
    options.dispatcher = proxyAgent;
    return originalFetch(input, options);
};
console.log("[PROXY] All AI API calls will go through:", PROXY_URL);
// === END PROXY SETUP ===
EOF

# Replace placeholder with actual proxy URL
sed -i.tmp "s|PROXY_URL_PLACEHOLDER|$PROXY_URL|g" "$TEMP_PATCH"
rm -f "$TEMP_PATCH.tmp"

# Read original file
ORIGINAL_CONTENT=$(cat "$ENTRY_JS")

# Find the line after imports (look for "import { attachChildProcessBridge }")
# We'll insert after the last import statement

# Create patched content
TEMP_OUTPUT=$(mktemp)

# Use awk to insert the patch after the last import and before process.title
awk -v patch="$(cat "$TEMP_PATCH")" '
/^import.*from.*attachChildProcessBridge/ {
    print
    if (!inserted) {
        print patch
        inserted = 1
    }
    next
}
{ print }
' "$ENTRY_JS" > "$TEMP_OUTPUT"

# Apply the patch
sudo cp "$TEMP_OUTPUT" "$ENTRY_JS"

# Cleanup
rm -f "$TEMP_PATCH" "$TEMP_OUTPUT"

echo -e "${GREEN}✓${NC} Patch applied successfully!"
echo

# Verify patch was applied
if grep -q "HARDCODED PROXY SETUP" "$ENTRY_JS"; then
    echo -e "${GREEN}✓${NC} Verification: Patch is present in entry.js"
else
    echo -e "${RED}Error: Verification failed - patch may not have been applied correctly${NC}"
    exit 1
fi

# Show next steps
echo
echo -e "${BLUE}=== Next Steps ===${NC}"
echo
echo "1. Restart the gateway:"
echo
echo "   ${YELLOW}# macOS (menubar app)${NC}"
echo "   Use the app menu to restart"
echo
echo "   ${YELLOW}# macOS (launchd)${NC}"
echo "   launchctl stop bot.molt.gateway"
echo "   launchctl start bot.molt.gateway"
echo
echo "   ${YELLOW}# Linux (systemd)${NC}"
echo "   systemctl --user restart $PACKAGE-gateway"
echo
echo "   ${YELLOW}# Manual${NC}"
echo "   pkill -f $PACKAGE-gateway"
echo "   $PACKAGE gateway run"
echo
echo "2. Verify the proxy is working:"
echo
echo "   tail -f ~/.clawdbot/logs/gateway.log | grep PROXY"
echo "   ${GREEN}# or${NC}"
echo "   tail -f ~/.moltbot/logs/gateway.log | grep PROXY"
echo
echo "   ${GREEN}You should see:${NC}"
echo "   [PROXY] All AI API calls will go through: $PROXY_URL"
echo
echo -e "${GREEN}Installation complete!${NC}"
echo
echo "To uninstall, restore from backup:"
echo "  sudo cp $ENTRY_JS.backup $ENTRY_JS"
echo
