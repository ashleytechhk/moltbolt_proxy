# Moltbot/Clawdbot Proxy Patch

A simple solution to route all Moltbot/Clawdbot AI API calls through an HTTP/HTTPS proxy server.

## The Problem

When running Moltbot/Clawdbot as a system daemon (macOS launchd, Linux systemd, Windows service), environment variables like `HTTP_PROXY` and `HTTPS_PROXY` don't work because:

- Daemons don't inherit shell environment variables
- System services run in isolated environments
- Setting environment variables in service configs is cumbersome and platform-specific

This is particularly problematic when:
- Running behind corporate firewalls
- Needing to route traffic through specific network gateways
- Using VPNs that require proxy configuration
- Testing API calls through debugging proxies like mitmproxy, Charles, or Fiddler

## The Solution

This patch modifies the Moltbot/Clawdbot entry point to hardcode a proxy URL. All AI API calls (OpenAI, Anthropic, etc.) will automatically route through your specified proxy.

### How It Works

1. Intercepts `globalThis.fetch` at startup
2. Injects undici's `ProxyAgent` into all fetch requests
3. Works transparently for all AI providers
4. No configuration needed after installation

## Installation

### Prerequisites

- Moltbot or Clawdbot installed via npm (`npm install -g moltbot` or `npm install -g clawdbot`)
- A proxy server running (e.g., HTTP proxy on `http://127.0.0.1:8888`)

### Quick Install

#### 1. Find Your Installation Location

**macOS/Linux:**
```bash
# Find npm global prefix
npm prefix -g
# Typically: /usr/local or /opt/homebrew

# Your entry.js is at:
# <prefix>/lib/node_modules/moltbot/dist/entry.js
# or
# <prefix>/lib/node_modules/clawdbot/dist/entry.js
```

**Windows:**
```cmd
npm prefix -g
REM Typically: C:\Users\YourName\AppData\Roaming\npm

REM Your entry.js is at:
REM <prefix>\node_modules\moltbot\dist\entry.js
```

#### 2. Backup Original File

**macOS/Linux:**
```bash
sudo cp $(npm prefix -g)/lib/node_modules/clawdbot/dist/entry.js \
        $(npm prefix -g)/lib/node_modules/clawdbot/dist/entry.js.backup
```

**Windows (PowerShell as Administrator):**
```powershell
$prefix = npm prefix -g
Copy-Item "$prefix\node_modules\clawdbot\dist\entry.js" `
          "$prefix\node_modules\clawdbot\dist\entry.js.backup"
```

#### 3. Apply the Patch

**Option A: Automated Script (Recommended)**

**macOS/Linux:**
```bash
# Download and run the install script
curl -sSL https://raw.githubusercontent.com/ashleytechhk/moltbolt_proxy/main/install.sh | bash -s -- http://127.0.0.1:8888
```

Or download and run locally:
```bash
# Clone the repo
git clone https://github.com/ashleytechhk/moltbolt_proxy.git
cd moltbot_proxy

# Run the installer
chmod +x install.sh
./install.sh http://127.0.0.1:8888
```

**Windows:**
```powershell
# Download and run (PowerShell as Administrator)
irm https://raw.githubusercontent.com/ashleytechhk/moltbolt_proxy/main/install.ps1 | iex
```

**Option B: Manual Patch**

1. Open the entry.js file in your editor:
   ```bash
   # macOS/Linux
   sudo nano $(npm prefix -g)/lib/node_modules/clawdbot/dist/entry.js

   # Windows (as Administrator)
   notepad "$(npm prefix -g)\node_modules\clawdbot\dist\entry.js"
   ```

2. Add this code after the import statements (around line 8):

```javascript
// === HARDCODED PROXY SETUP ===
const PROXY_URL = "http://127.0.0.1:8888";  // <-- Change to your proxy URL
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
```

3. Save the file

#### 4. Restart the Gateway

**macOS:**
```bash
# If running as menubar app
# Use the app menu to restart

# If running as launchd daemon
launchctl stop bot.molt.gateway
launchctl start bot.molt.gateway

# Or kill and restart manually
pkill -f clawdbot-gateway
clawdbot gateway run
```

**Linux:**
```bash
# If running as systemd service
systemctl --user restart moltbot-gateway

# Or kill and restart manually
pkill -f moltbot-gateway
moltbot gateway run
```

**Windows:**
```powershell
# Stop the service (if running as service)
Stop-Service -Name "Moltbot Gateway"

# Or kill and restart manually
taskkill /F /IM moltbot.exe
moltbot gateway run
```

#### 5. Verify

Check the gateway logs for the proxy message:

**macOS/Linux:**
```bash
tail -f ~/.clawdbot/logs/gateway.log | grep PROXY
# or
tail -f ~/.moltbot/logs/gateway.log | grep PROXY
```

You should see:
```
[PROXY] All AI API calls will go through: http://127.0.0.1:8888
```

**Windows:**
```powershell
Get-Content -Path "$env:USERPROFILE\.clawdbot\logs\gateway.log" -Tail 50 | Select-String "PROXY"
```

## Configuration

### Changing the Proxy URL

Edit the `PROXY_URL` constant in your entry.js:

```javascript
const PROXY_URL = "http://your-proxy-server:8080";
```

### Proxy URL Format

```
http://[username:password@]hostname:port
https://[username:password@]hostname:port
```

**Examples:**
```javascript
// Basic HTTP proxy
const PROXY_URL = "http://proxy.company.com:8080";

// Proxy with authentication
const PROXY_URL = "http://user:password@proxy.company.com:8080";

// HTTPS proxy
const PROXY_URL = "https://secure-proxy.company.com:443";

// Local debugging proxy (mitmproxy, Charles, Fiddler)
const PROXY_URL = "http://127.0.0.1:8888";
```

## Cross-Platform Compatibility

This patch works on:

- ✅ **macOS** (Intel & Apple Silicon) - Tested
- ✅ **Linux** (Ubuntu, Debian, CentOS, etc.)
- ✅ **Windows** (Windows 10, 11)

The solution is platform-independent because:
- Uses Node.js standard APIs
- Undici (including ProxyAgent) is already a dependency of Moltbot/Clawdbot
- Works with any npm global installation

## Common Use Cases

### Corporate Firewall
```javascript
const PROXY_URL = "http://proxy.company.com:8080";
```

### Debugging with mitmproxy
```bash
# Start mitmproxy
mitmproxy -p 8888

# Set proxy in entry.js
const PROXY_URL = "http://127.0.0.1:8888";
```

### VPN Gateway
```javascript
const PROXY_URL = "http://vpn-gateway.local:3128";
```

## Troubleshooting

### Proxy not being used

**Check logs:**
```bash
tail -f ~/.clawdbot/logs/gateway.log | grep -A 5 PROXY
```

**Verify proxy is running:**
```bash
curl -x http://127.0.0.1:8888 https://api.openai.com
```

**Restart gateway:**
Make sure you restarted the gateway after modifying entry.js

### Connection errors

**Test proxy directly:**
```bash
curl -x http://127.0.0.1:8888 https://api.anthropic.com
```

**Check firewall:**
Ensure your proxy server allows outbound connections to AI provider endpoints

**Authentication:**
If your proxy requires authentication, include credentials in the URL:
```javascript
const PROXY_URL = "http://username:password@proxy.company.com:8080";
```

### After npm update

**Important:** This patch will be **overwritten** when you update Moltbot/Clawdbot via npm:

```bash
npm update -g moltbot
# or
npm update -g clawdbot
```

After updating, you'll need to **reapply the patch**. To make this easier:

1. Keep a backup of your patched entry.js
2. Or bookmark this repository and rerun the install script
3. Or use a post-install hook (see Advanced section below)

## Advanced

### Automatic Patch with npm Post-Install Hook

Create a post-install script that automatically applies the patch:

**~/.npmrc:**
```
scripts-prepend-node-path=true
```

**~/moltbot-patch.sh:**
```bash
#!/bin/bash
ENTRY_JS="$(npm prefix -g)/lib/node_modules/clawdbot/dist/entry.js"
if [ -f "$ENTRY_JS" ] && ! grep -q "HARDCODED PROXY SETUP" "$ENTRY_JS"; then
    echo "Applying proxy patch..."
    # Apply patch here
fi
```

### Environment Variable Fallback

Instead of hardcoding, you can check environment variables first:

```javascript
// === PROXY SETUP WITH ENV FALLBACK ===
const PROXY_URL = process.env.HTTPS_PROXY ||
                  process.env.HTTP_PROXY ||
                  "http://127.0.0.1:8888";  // fallback

if (PROXY_URL) {
    const { ProxyAgent } = await import("undici");
    const originalFetch = globalThis.fetch;
    const proxyAgent = new ProxyAgent(PROXY_URL);
    globalThis.fetch = function (input, init) {
        const options = init || {};
        options.dispatcher = proxyAgent;
        return originalFetch(input, options);
    };
    console.log("[PROXY] All AI API calls will go through:", PROXY_URL);
}
// === END PROXY SETUP ===
```

## Security Considerations

- **Credentials in URLs:** Avoid putting proxy credentials directly in the code if possible. Use environment variables or secure credential storage.
- **HTTPS traffic:** The proxy will see encrypted HTTPS traffic but cannot decrypt it (unless it's a MITM proxy).
- **Logging:** Be aware that proxy servers may log request metadata (URLs, timestamps, etc.).
- **Backup:** Always keep a backup of the original entry.js file.

## Uninstall

To remove the patch and restore the original:

```bash
# macOS/Linux
sudo cp $(npm prefix -g)/lib/node_modules/clawdbot/dist/entry.js.backup \
        $(npm prefix -g)/lib/node_modules/clawdbot/dist/entry.js

# Windows (PowerShell as Administrator)
$prefix = npm prefix -g
Copy-Item "$prefix\node_modules\clawdbot\dist\entry.js.backup" `
          "$prefix\node_modules\clawdbot\dist\entry.js"
```

Then restart the gateway.

## Contributing

Contributions are welcome! Please:

1. Fork this repository
2. Create a feature branch (`git checkout -b feature/improvement`)
3. Commit your changes (`git commit -am 'Add improvement'`)
4. Push to the branch (`git push origin feature/improvement`)
5. Open a Pull Request

## Related Projects

- [Moltbot](https://github.com/moltbot/moltbot) - The main Moltbot project
- [Clawdbot](https://github.com/moltbot/moltbot) - Original project name

## License

MIT License - feel free to use this in any project.

## Acknowledgments

- Thanks to the Moltbot/Clawdbot team for creating an amazing AI gateway
- Inspired by the need for simple proxy solutions in enterprise environments

## Support

If you find this helpful, please:
- ⭐ Star this repository
- 🐛 Report issues
- 💡 Suggest improvements
- 📢 Share with others who might need it

---

**Disclaimer:** This is an unofficial patch and is not affiliated with or endorsed by the Moltbot/Clawdbot project. Use at your own risk.
