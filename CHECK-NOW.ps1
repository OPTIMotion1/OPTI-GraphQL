# Quick Check - Current Assets Status
$BACKEND = "https://opti-graphql-1.onrender.com"

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "ASSETS STATUS CHECK - $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""

# Step 1: Check if backend is awake
Write-Host "[1/3] Checking if backend is online..." -ForegroundColor Yellow
try {
    $health = Invoke-WebRequest -Uri "$BACKEND/api/health" -UseBasicParsing -TimeoutSec 30
    Write-Host "      Backend is online (HTTP $($health.StatusCode))" -ForegroundColor Green
} catch {
    Write-Host "      Backend might be sleeping or down" -ForegroundColor Red
    Write-Host "      Trying login anyway (this will wake it up)..." -ForegroundColor Yellow
}

Write-Host ""

# Step 2: Login
Write-Host "[2/3] Logging in..." -ForegroundColor Yellow
$loginBody = '{"username":"admin","password":"Optimotion@2026"}'

try {
    $loginResponse = Invoke-RestMethod -Uri "$BACKEND/api/auth/login" `
        -Method POST `
        -ContentType "application/json" `
        -Body $loginBody `
        -TimeoutSec 60
    
    if ($loginResponse.success) {
        Write-Host "      Login successful" -ForegroundColor Green
        $token = $loginResponse.token
    } else {
        Write-Host "      Login failed: $($loginResponse.message)" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "      Login request failed" -ForegroundColor Red
    Write-Host "      Error: $_" -ForegroundColor Red
    Write-Host ""
    Write-Host "      Possible reasons:" -ForegroundColor Yellow
    Write-Host "      - Backend is sleeping (Render free tier)" -ForegroundColor Yellow
    Write-Host "      - Backend is starting up (wait 30-60 seconds)" -ForegroundColor Yellow
    Write-Host "      - Wrong credentials" -ForegroundColor Yellow
    exit 1
}

Write-Host ""

# Step 3: Get assets
Write-Host "[3/3] Fetching assets..." -ForegroundColor Yellow

$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

$timestamp = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()

try {
    $assetsResponse = Invoke-RestMethod -Uri "$BACKEND/api/assets?_t=$timestamp" `
        -Method GET `
        -Headers $headers `
        -TimeoutSec 60
    
    Write-Host ""
    Write-Host "===============================================" -ForegroundColor Cyan
    Write-Host "RESULTS" -ForegroundColor Cyan
    Write-Host "===============================================" -ForegroundColor Cyan
    
    if ($assetsResponse.success) {
        $count = $assetsResponse.data.assets.Count
        $total = $assetsResponse.data.total
        
        Write-Host "SUCCESS: Assets fetched" -ForegroundColor Green
        Write-Host ""
        Write-Host "Total in VoltCred:  $total" -ForegroundColor White
        Write-Host "Assets Returned:    $count" -ForegroundColor White
        
        if ($assetsResponse.data.counts) {
            Write-Host ""
            Write-Host "Status Breakdown:" -ForegroundColor Yellow
            Write-Host "  Moving:    $($assetsResponse.data.counts.moving)" -ForegroundColor Green
            Write-Host "  Idle:      $($assetsResponse.data.counts.idle)" -ForegroundColor Yellow
            Write-Host "  Offline:   $($assetsResponse.data.counts.offline)" -ForegroundColor Red
            Write-Host "  Untracked: $($assetsResponse.data.counts.untracked)" -ForegroundColor Gray
        }
        
        Write-Host ""
        Write-Host "First 5 vehicles:" -ForegroundColor Yellow
        $assetsResponse.data.assets | Select-Object -First 5 | ForEach-Object {
            Write-Host "  - $($_.id) ($($_.status))" -ForegroundColor Gray
        }
        
        Write-Host ""
        Write-Host "===============================================" -ForegroundColor Cyan
        
        # Analysis
        if ($count -lt 50) {
            Write-Host ""
            Write-Host "!! WARNING: Only $count vehicles returned !!" -ForegroundColor Red
            Write-Host "Expected around 59 vehicles" -ForegroundColor Red
            Write-Host "The disappearing issue is happening RIGHT NOW!" -ForegroundColor Red
        } elseif ($count -ge 59) {
            Write-Host ""
            Write-Host "All vehicles visible - System OK" -ForegroundColor Green
        }
        
    } else {
        Write-Host "FAILED: $($assetsResponse.error)" -ForegroundColor Red
        Write-Host ""
        Write-Host "Error Type: $($assetsResponse.errorType)" -ForegroundColor Red
        
        if ($assetsResponse.error -like "*Bifrost*" -or $assetsResponse.error -like "*external_id*") {
            Write-Host ""
            Write-Host "!! BIFROST SESSION EXPIRED !!" -ForegroundColor Red
            Write-Host "This is the root cause of disappearing vehicles" -ForegroundColor Yellow
            Write-Host ""
            Write-Host "Solution: Deploy the fix on Render" -ForegroundColor Yellow
            Write-Host "(Clear build cache & deploy)" -ForegroundColor Yellow
        }
    }
    
} catch {
    Write-Host ""
    Write-Host "FAILED: Request error" -ForegroundColor Red
    Write-Host "Error: $_" -ForegroundColor Red
}

Write-Host ""
