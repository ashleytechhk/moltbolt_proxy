# Moltbot/Clawdbot Proxy Patch Installer (PowerShell)
# Usage: .\install.ps1 -ProxyUrl "http://127.0.0.1:8888" -Package "clawdbot"
#
# Example:
#   .\install.ps1 -ProxyUrl "http://127.0.0.1:8888" -Package "clawdbot"
#
# Run as Administrator!

param(
    [string]$ProxyUrl = "http://127.0.0.1:8888",
    [ValidateSet("moltbot", "clawdbot")]
    [string]$Package = "clawdbot"
)

# Check if running as Administrator
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "ERROR: This script must be run as Administrator" -ForegroundColor Red
    Write-Host "Right-click PowerShell and select 'Run as Administrator'" -ForegroundColor Yellow
    exit 1
}

Write-Host "=== Moltbot/Clawdbot Proxy Patch Installer ===" -ForegroundColor Blue
Write-Host

# Check if package is installed
$packagePath = Get-Command $Package -ErrorAction SilentlyContinue
if (-not $packagePath) {
    Write-Host "ERROR: $Package is not installed" -ForegroundColor Red
    Write-Host "Install it with: npm install -g $Package" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Found $Package`: $($packagePath.Source)" -ForegroundColor Green

# Find npm global prefix
try {
    $npmPrefix = npm prefix -g
    if (-not $npmPrefix) {
        throw "npm prefix returned empty"
    }
} catch {
    Write-Host "ERROR: Could not determine npm global prefix" -ForegroundColor Red
    exit 1
}

Write-Host "✓ npm global prefix: $npmPrefix" -ForegroundColor Green

# Determine entry.js path
$entryJs = Join-Path $npmPrefix "node_modules\$Package\dist\entry.js"

# Check if entry.js exists
if (-not (Test-Path $entryJs)) {
    Write-Host "ERROR: Could not find entry.js at: $entryJs" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Found entry.js: $entryJs" -ForegroundColor Green
Write-Host

# Check if already patched
$content = Get-Content $entryJs -Raw
if ($content -match "HARDCODED PROXY SETUP") {
    Write-Host "WARNING: entry.js appears to already be patched" -ForegroundColor Yellow
    $response = Read-Host "Do you want to re-patch with new proxy URL? (y/n)"
    if ($response -notmatch "^[Yy]$") {
        Write-Host "Aborted."
        exit 0
    }
    # Restore from backup if exists
    $backupPath = "$entryJs.backup"
    if (Test-Path $backupPath) {
        Write-Host "Removing old patch..."
        Copy-Item $backupPath $entryJs -Force
        Write-Host "✓ Restored from backup" -ForegroundColor Green
    } else {
        Write-Host "WARNING: No backup found. Continuing anyway..." -ForegroundColor Yellow
    }
}

# Create backup
Write-Host "Creating backup..."
$backupPath = "$entryJs.backup"
if (Test-Path $backupPath) {
    Write-Host "Backup already exists, skipping" -ForegroundColor Yellow
} else {
    Copy-Item $entryJs $backupPath -Force
    Write-Host "✓ Backup created: $backupPath" -ForegroundColor Green
}

# Create patch content
Write-Host
Write-Host "Applying proxy patch with URL: $ProxyUrl"

$patchContent = @"
// === HARDCODED PROXY SETUP ===
const PROXY_URL = "$ProxyUrl";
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
"@

# Read original file
$originalContent = Get-Content $entryJs -Raw

# Find the insertion point (after the last import statement)
# Insert after "import { attachChildProcessBridge } from ..."
$lines = Get-Content $entryJs
$newLines = @()
$patchInserted = $false

foreach ($line in $lines) {
    $newLines += $line
    if (-not $patchInserted -and $line -match "import.*attachChildProcessBridge") {
        $newLines += $patchContent
        $patchInserted = $true
    }
}

# Write patched content
$newLines | Out-File $entryJs -Encoding UTF8 -Force

Write-Host "✓ Patch applied successfully!" -ForegroundColor Green
Write-Host

# Verify patch was applied
$patchedContent = Get-Content $entryJs -Raw
if ($patchedContent -match "HARDCODED PROXY SETUP") {
    Write-Host "✓ Verification: Patch is present in entry.js" -ForegroundColor Green
} else {
    Write-Host "ERROR: Verification failed - patch may not have been applied correctly" -ForegroundColor Red
    exit 1
}

# Show next steps
Write-Host
Write-Host "=== Next Steps ===" -ForegroundColor Blue
Write-Host
Write-Host "1. Restart the gateway:"
Write-Host
Write-Host "   # If running as Windows service" -ForegroundColor Yellow
Write-Host "   Stop-Service -Name `"$Package Gateway`""
Write-Host "   Start-Service -Name `"$Package Gateway`""
Write-Host
Write-Host "   # Manual" -ForegroundColor Yellow
Write-Host "   taskkill /F /IM $Package.exe"
Write-Host "   $Package gateway run"
Write-Host
Write-Host "2. Verify the proxy is working:"
Write-Host
Write-Host "   Get-Content -Path `"`$env:USERPROFILE\.clawdbot\logs\gateway.log`" -Tail 50 | Select-String `"PROXY`""
Write-Host "   # or" -ForegroundColor Green
Write-Host "   Get-Content -Path `"`$env:USERPROFILE\.moltbot\logs\gateway.log`" -Tail 50 | Select-String `"PROXY`""
Write-Host
Write-Host "   You should see:" -ForegroundColor Green
Write-Host "   [PROXY] All AI API calls will go through: $ProxyUrl"
Write-Host
Write-Host "Installation complete!" -ForegroundColor Green
Write-Host
Write-Host "To uninstall, restore from backup:"
Write-Host "  Copy-Item `"$backupPath`" `"$entryJs`" -Force"
Write-Host
