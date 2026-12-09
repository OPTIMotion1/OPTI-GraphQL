# Dashboard Check Logger - Creates proof log of vehicle count over time
# Run this every hour to build evidence of appearing/disappearing vehicles

$logFile = "dashboard-check-history.txt"
$timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
$BACKEND = "https://opti-graphql-1.onrender.com"

Write-Host "[$timestamp] Checking dashboard..." -ForegroundColor Cyan

try {
    # Login
    $login = Invoke-RestMethod -Uri "$BACKEND/api/auth/login" `
        -Method POST `
        -ContentType "application/json" `
        -Body '{"username":"admin","password":"Optimotion@2026"}' `
        -TimeoutSec 60
    
    # Get assets
    $headers = @{ "Authorization" = "Bearer $($login.token)" }
    $timestamp_param = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()
    $assets = Invoke-RestMethod -Uri "$BACKEND/api/assets?_t=$timestamp_param" `
        -Headers $headers `
        -TimeoutSec 60
    
    # Log results
    if ($assets.success) {
        $total = $assets.data.total
        $count = $assets.data.assets.Count
        
        if ($assets.data.counts) {
            $moving = $assets.data.counts.moving
            $idle = $assets.data.counts.idle
            $offline = $assets.data.counts.offline
            
            $logLine = "[$timestamp] SUCCESS - Total: $total, Returned: $count (Moving: $moving, Idle: $idle, Offline: $offline)"
            
            if ($count -lt 50) {
                $logLine += " <<< WARNING: LOW COUNT!"
                Write-Host $logLine -ForegroundColor Red
            } else {
                Write-Host $logLine -ForegroundColor Green
            }
        } else {
            $logLine = "[$timestamp] SUCCESS - Total: $total, Returned: $count"
            Write-Host $logLine -ForegroundColor Green
        }
        
        $logLine | Out-File -Append $logFile
        
    } else {
        $error_msg = $assets.error
        $logLine = "[$timestamp] FAILED - Error: $error_msg"
        
        Write-Host $logLine -ForegroundColor Red
        $logLine | Out-File -Append $logFile
        
        if ($error_msg -like "*Bifrost*" -or $error_msg -like "*external_id*") {
            $bifrostLine = "[$timestamp] !!! BIFROST SESSION EXPIRY DETECTED !!!"
            Write-Host $bifrostLine -ForegroundColor Red -BackgroundColor Yellow
            $bifrostLine | Out-File -Append $logFile
        }
    }
    
} catch {
    $errorLine = "[$timestamp] ERROR - Exception: $_"
    Write-Host $errorLine -ForegroundColor Red
    $errorLine | Out-File -Append $logFile
}

Write-Host "Log saved to: $logFile" -ForegroundColor Gray
