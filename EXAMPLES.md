# Usage Examples

This document provides real-world examples of using the Moltbot/Clawdbot proxy patch.

## Table of Contents

- [Corporate Firewall](#corporate-firewall)
- [Debugging with mitmproxy](#debugging-with-mitmproxy)
- [Debugging with Charles Proxy](#debugging-with-charles-proxy)
- [VPN Gateway](#vpn-gateway)
- [Development Proxy](#development-proxy)
- [Multiple Environments](#multiple-environments)

---

## Corporate Firewall

### Scenario
Your company requires all internet traffic to go through a corporate proxy server.

### Setup

**Install the patch:**
```bash
./install.sh http://proxy.company.com:8080 clawdbot
```

**With authentication:**
Edit the `PROXY_URL` in entry.js:
```javascript
const PROXY_URL = "http://username:password@proxy.company.com:8080";
```

**Restart:**
```bash
pkill -f clawdbot-gateway
clawdbot gateway run
```

**Verify:**
```bash
tail -f ~/.clawdbot/logs/gateway.log | grep PROXY
```

---

## Debugging with mitmproxy

### Scenario
You want to inspect and debug AI API calls during development.

### Setup

**1. Install mitmproxy:**
```bash
# macOS
brew install mitmproxy

# Linux
pip install mitmproxy

# Windows
choco install mitmproxy
```

**2. Start mitmproxy:**
```bash
mitmproxy -p 8888
```

**3. Apply the patch:**
```bash
./install.sh http://127.0.0.1:8888 clawdbot
```

**4. Install mitmproxy certificate:**
```bash
# Visit in browser after starting mitmproxy
http://mitm.it
```

**5. Restart gateway and watch traffic:**
```bash
pkill -f clawdbot-gateway
clawdbot gateway run
```

Now all AI API calls will be visible in the mitmproxy interface!

### What You'll See

- API request headers
- Request/response bodies
- Timing information
- Error responses

### Useful mitmproxy Commands

- `f` - Set filter (e.g., `~d api.anthropic.com`)
- `z` - Clear event log
- `q` - Quit
- `?` - Help

---

## Debugging with Charles Proxy

### Scenario
You're on Windows/macOS and prefer a GUI debugging proxy.

### Setup

**1. Start Charles Proxy:**
- Open Charles
- Go to Proxy → Proxy Settings
- Note the port (default: 8888)

**2. Apply the patch:**

**Windows:**
```powershell
.\install.ps1 -ProxyUrl "http://127.0.0.1:8888" -Package "clawdbot"
```

**macOS:**
```bash
./install.sh http://127.0.0.1:8888 clawdbot
```

**3. Enable SSL Proxying in Charles:**
- Proxy → SSL Proxying Settings
- Add location: `*.anthropic.com`, `*.openai.com`, etc.

**4. Install Charles Certificate:**
- Help → SSL Proxying → Install Charles Root Certificate

**5. Restart gateway:**
```bash
# Windows
taskkill /F /IM clawdbot.exe
clawdbot gateway run

# macOS
pkill -f clawdbot-gateway
clawdbot gateway run
```

Now you can see all API calls in Charles with full SSL decryption!

---

## VPN Gateway

### Scenario
You want all AI traffic to go through a specific VPN gateway on your network.

### Setup

**1. Set up VPN gateway with proxy:**
On your VPN gateway machine, set up a simple proxy:
```bash
# Using squid
sudo apt-get install squid
sudo systemctl start squid
```

**2. Apply the patch on client:**
```bash
./install.sh http://vpn-gateway.local:3128 clawdbot
```

**3. Restart gateway:**
```bash
systemctl --user restart clawdbot-gateway
```

Now all AI API calls will route through your VPN gateway!

---

## Development Proxy

### Scenario
You're developing locally and want to test different proxy configurations.

### Setup: Environment Variable Fallback

Edit entry.js to support environment variables:

```javascript
// === PROXY SETUP WITH ENV FALLBACK ===
const PROXY_URL = process.env.HTTPS_PROXY ||
                  process.env.HTTP_PROXY ||
                  "http://127.0.0.1:8888";  // development default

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

Now you can switch proxies without editing files:

```bash
# Use development proxy
HTTPS_PROXY=http://127.0.0.1:8888 clawdbot gateway run

# Use staging proxy
HTTPS_PROXY=http://staging-proxy:8080 clawdbot gateway run

# Use production proxy
HTTPS_PROXY=http://prod-proxy:8080 clawdbot gateway run
```

---

## Multiple Environments

### Scenario
You manage multiple Moltbot instances across dev/staging/prod environments.

### Setup: Configuration Management

**1. Create environment-specific scripts:**

**dev.sh:**
```bash
#!/bin/bash
export HTTPS_PROXY=http://dev-proxy:8888
clawdbot gateway run
```

**staging.sh:**
```bash
#!/bin/bash
export HTTPS_PROXY=http://staging-proxy:8080
clawdbot gateway run
```

**prod.sh:**
```bash
#!/bin/bash
export HTTPS_PROXY=http://prod-proxy:8080
clawdbot gateway run
```

**2. Use the environment variable fallback version of the patch**

**3. Run appropriate script for each environment:**
```bash
# Development
./dev.sh

# Staging
./staging.sh

# Production
./prod.sh
```

---

## Testing Proxy Configuration

### Verify proxy is being used:

**Method 1: Check logs**
```bash
tail -f ~/.clawdbot/logs/gateway.log | grep PROXY
```

**Method 2: Monitor proxy logs**
```bash
# mitmproxy
# Check the console output

# squid
tail -f /var/log/squid/access.log

# Charles
# Check the "Proxy" tab in the GUI
```

**Method 3: Test with curl**
```bash
# Verify proxy accepts connections
curl -x http://127.0.0.1:8888 https://api.anthropic.com
```

---

## Advanced: Conditional Proxying

### Scenario
Only proxy specific domains through the proxy.

This requires custom code in entry.js:

```javascript
// === CONDITIONAL PROXY SETUP ===
const PROXY_URL = "http://127.0.0.1:8888";
const PROXY_DOMAINS = ["api.anthropic.com", "api.openai.com"];

const { ProxyAgent } = await import("undici");
const originalFetch = globalThis.fetch;
const proxyAgent = new ProxyAgent(PROXY_URL);

globalThis.fetch = function (input, init) {
    const url = typeof input === "string" ? input : input.url || input.href;

    // Check if URL matches proxy domains
    const shouldProxy = PROXY_DOMAINS.some(domain => url.includes(domain));

    if (shouldProxy) {
        const options = init || {};
        options.dispatcher = proxyAgent;
        console.log("[PROXY] Routing through proxy:", url);
        return originalFetch(input, options);
    } else {
        console.log("[DIRECT] Direct connection:", url);
        return originalFetch(input, init);
    }
};
console.log("[PROXY] Conditional proxy enabled for:", PROXY_DOMAINS.join(", "));
// === END CONDITIONAL PROXY SETUP ===
```

---

## Troubleshooting Examples

### Connection Refused

**Symptom:**
```
Error: connect ECONNREFUSED 127.0.0.1:8888
```

**Solution:**
Verify proxy is running:
```bash
# Test proxy
curl -x http://127.0.0.1:8888 https://httpbin.org/ip

# Start proxy if not running
mitmproxy -p 8888
```

### Authentication Required

**Symptom:**
```
Error: 407 Proxy Authentication Required
```

**Solution:**
Add credentials to proxy URL:
```javascript
const PROXY_URL = "http://username:password@proxy.company.com:8080";
```

### SSL Certificate Errors

**Symptom:**
```
Error: self signed certificate in certificate chain
```

**Solution:**
Install proxy's SSL certificate or disable verification (development only):
```javascript
// Development only - not recommended for production
process.env.NODE_TLS_REJECT_UNAUTHORIZED = '0';
```

---

## Need Help?

If these examples don't cover your use case:

1. Check the [main README](README.md)
2. Search [existing issues](https://github.com/ashleytechhk/moltbolt_proxy/issues)
3. Create a [new issue](https://github.com/ashleytechhk/moltbolt_proxy/issues/new) with your use case

---

**Happy proxying! 🦞**
