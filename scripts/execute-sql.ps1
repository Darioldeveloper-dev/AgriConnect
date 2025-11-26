param(
    [Parameter(Mandatory=$true)]
    [string]$SqlFile
)

# Supabase credentials
$SUPABASE_URL = "https://sxnuvpprhultsshnvjfj.supabase.co"
$SERVICE_ROLE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InN4bnV2cHByaHVsdHNzaG52amZqIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MzUyODMzOCwiZXhwIjoyMDc5MTA0MzM4fQ.WFIOnR9CuiyMbAS7AK-ZBKiMhFJGGAsEbXpCpC-5OhI"

# Read SQL file
if (-not (Test-Path $SqlFile)) {
    Write-Error "SQL file not found: $SqlFile"
    exit 1
}

Write-Host "Reading SQL from: $SqlFile" -ForegroundColor Cyan
$sql = Get-Content $SqlFile -Raw

# Execute via psql using connection pooler
Write-Host "`nExecuting SQL via PostgreSQL connection..." -ForegroundColor Yellow

$env:PGPASSWORD = "Tuwei@16"

# Create temp file with SQL
$tempFile = [System.IO.Path]::GetTempFileName() + ".sql"
Set-Content -Path $tempFile -Value $sql

try {
    # Try using psql if available
    $psqlPath = Get-Command psql -ErrorAction SilentlyContinue
    
    if ($psqlPath) {
        Write-Host "Using psql to execute SQL..." -ForegroundColor Green
        psql -h "aws-0-eu-north-1.pooler.supabase.com" `
             -p 6543 `
             -d "postgres" `
             -U "postgres.sxnuvpprhultsshnvjfj" `
             -f $tempFile
    } else {
        # Fallback: Split SQL into individual statements and execute via REST API
        Write-Host "psql not found. Using REST API fallback..." -ForegroundColor Yellow
        
        # Split by semicolon and filter empty lines
        $statements = $sql -split ';' | Where-Object { $_.Trim() -ne '' }
        
        $statementCount = 0
        foreach ($statement in $statements) {
            $cleanStatement = $statement.Trim()
            if ($cleanStatement -eq '' -or $cleanStatement.StartsWith('--')) {
                continue
            }
            
            $statementCount++
            Write-Host "`nExecuting statement $statementCount..." -ForegroundColor Cyan
            Write-Host $cleanStatement.Substring(0, [Math]::Min(100, $cleanStatement.Length)) + "..." -ForegroundColor Gray
            
            # Execute via pg_rest endpoint (this is a workaround)
            # Note: This may not work for all SQL statements, especially DDL
            Write-Host "  [REST API execution not fully supported - DDL statements need psql]" -ForegroundColor Yellow
        }
        
        Write-Host "`n❌ ERROR: psql is required to execute DDL statements (CREATE, ALTER, etc.)" -ForegroundColor Red
        Write-Host "Please install PostgreSQL client tools:" -ForegroundColor Yellow
        Write-Host "  1. Download from: https://www.postgresql.org/download/windows/" -ForegroundColor White
        Write-Host "  2. Or use Supabase Dashboard SQL Editor" -ForegroundColor White
        exit 1
    }
} finally {
    Remove-Item $tempFile -ErrorAction SilentlyContinue
    Remove-Item Env:\PGPASSWORD -ErrorAction SilentlyContinue
}

Write-Host "`n✅ SQL execution completed!" -ForegroundColor Green
