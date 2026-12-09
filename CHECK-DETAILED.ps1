# Detailed Assets Check - Shows Full Response
$BACKEND = "https://opti-graphql-1.onrender.com"

Write-Host "Logging in..." -ForegroundColor Yellow
$loginBody = '{"username":"admin","password":"Optimotion@2026"}'

$loginResponse = Invoke-RestMethod -Uri "$BACKEND/api/auth/login" `
    -Method POST `
    -ContentType "application/json" `
    -Body $loginBody `
    -TimeoutSec 60

Write-Host "Login successful, fetching assets..." -ForegroundColor Green
Write-Host ""

$headers = @{
    "Authorization" = "Bearer $($loginResponse.token)"
    "Content-Type" = "application/json"
}

$timestamp = [DateTimeOffset]::Now.ToUnixTimeMilliseconds()

$assetsResponse = Invoke-RestMethod -Uri "$BACKEND/api/assets?_t=$timestamp" `
    -Method GET `
    -Headers $headers `
    -TimeoutSec 60

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "FULL ASSETS RESPONSE" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""

# Convert to JSON and display
$assetsResponse | ConvertTo-Json -Depth 10

Write-Host ""
Write-Host "===============================================" -ForegroundColor Cyan
