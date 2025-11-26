# Quick screenshot capture from connected phone
# Usage: .\capture-screenshot.ps1

$timestamp = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"
$screenshotDir = "C:\Dev\AgriConnect\screenshots"
$screenshotPath = "$screenshotDir\agriconnect_$timestamp.png"

# Create screenshots directory if it doesn't exist
if (!(Test-Path $screenshotDir)) {
    New-Item -ItemType Directory -Path $screenshotDir | Out-Null
}

Write-Host "📸 Capturing screenshot from phone..." -ForegroundColor Cyan

# Capture screenshot from phone
adb shell screencap -p > "$screenshotPath"

if (Test-Path $screenshotPath) {
    Write-Host "✅ Screenshot saved: $screenshotPath" -ForegroundColor Green
    
    # Open the screenshot
    Start-Process $screenshotPath
    
    # Show file location
    Write-Host "`n📁 Location: $screenshotPath" -ForegroundColor Yellow
} else {
    Write-Host "❌ Failed to capture screenshot" -ForegroundColor Red
}
