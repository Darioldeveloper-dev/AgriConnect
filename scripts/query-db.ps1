# AgriConnect Supabase Database Query Script
# Usage: .\query-db.ps1 -Table "table_name" -Select "columns" -Limit 10

param(
    [Parameter(Mandatory=$true)]
    [string]$Table,
    
    [string]$Select = "*",
    [int]$Limit = 100,
    [string]$Filter = ""
)

# Load credentials from .env file
$envFile = Join-Path $PSScriptRoot ".env"
if (-not (Test-Path $envFile)) {
    Write-Host "Error: .env file not found at $envFile" -ForegroundColor Red
    Write-Host "Please create .env file with SUPABASE_URL and SUPABASE_ANON_KEY" -ForegroundColor Yellow
    exit 1
}

$env = @{}
Get-Content $envFile | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]+?)\s*=\s*(.+?)\s*$') {
        $env[$matches[1]] = $matches[2]
    }
}

$SUPABASE_URL = $env['SUPABASE_URL']
$ANON_KEY = $env['SUPABASE_ANON_KEY']

if (-not $SUPABASE_URL -or -not $ANON_KEY) {
    Write-Host "Error: SUPABASE_URL or SUPABASE_ANON_KEY not found in .env" -ForegroundColor Red
    exit 1
}

# Build query URL
$url = "$SUPABASE_URL/rest/v1/$Table`?select=$Select&limit=$Limit"
if ($Filter -ne "") {
    $url += "&$Filter"
}

# Headers
$headers = @{
    'apikey' = $ANON_KEY
    'Authorization' = "Bearer $ANON_KEY"
    'Prefer' = 'count=exact'
}

Write-Host "`n=== Querying: $Table ===" -ForegroundColor Green
Write-Host "URL: $url`n" -ForegroundColor Gray

try {
    $response = Invoke-WebRequest -Uri $url -Headers $headers -Method Get
    $data = $response.Content | ConvertFrom-Json
    
    # Show count
    if ($response.Headers['Content-Range']) {
        Write-Host "Total rows: $($response.Headers['Content-Range'])" -ForegroundColor Cyan
    }
    
    # Show data
    if ($data.Count -eq 0) {
        Write-Host "No data found" -ForegroundColor Yellow
    } else {
        $data | Format-Table -AutoSize
    }
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}
