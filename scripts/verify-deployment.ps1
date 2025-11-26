# Test if SQL deployment worked by checking if we can call the response time function

Write-Host "`n=== Testing Response Time Function ===" -ForegroundColor Cyan

# Get a farmer user ID first
cd c:\Dev\AgriConnect\scripts
Write-Host "Finding a farmer user..." -ForegroundColor Yellow
$farmers = & .\query-db.ps1 -Table "profiles" -Select "id,name,role" -Filter "role=eq.farmer" -Limit 1

if ($farmers) {
    Write-Host "✅ Found farmer user in database" -ForegroundColor Green
    
    # Try to query function (this would work if SQL was deployed)
    Write-Host "`nTo verify the function exists, run this in Supabase SQL Editor:" -ForegroundColor Yellow
    Write-Host "SELECT * FROM get_user_avg_response_time('$($farmers[0].id)');" -ForegroundColor White
} else {
    Write-Host "❌ No farmer users found" -ForegroundColor Red
}

Write-Host "`n=== Verification Instructions ===" -ForegroundColor Cyan
Write-Host @"

To verify the deployment succeeded, run these queries in Supabase SQL Editor:

1. Check if pg_cron extension is enabled:
   SELECT * FROM pg_extension WHERE extname = 'pg_cron';

2. Check if cron job exists:
   SELECT * FROM cron.job WHERE jobname = 'auto-expire-listings';

3. Check if messages table has new columns:
   SELECT column_name, data_type 
   FROM information_schema.columns 
   WHERE table_name = 'messages' 
   AND column_name IN ('is_first_reply', 'response_time_seconds');

4. Check if function exists:
   SELECT routine_name 
   FROM information_schema.routines 
   WHERE routine_name = 'get_user_avg_response_time';

If all 4 queries return results, deployment was successful! ✅

"@ -ForegroundColor White
