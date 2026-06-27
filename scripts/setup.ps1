#Requires -Version 5.1
param(
    [switch]$SkipNetwork
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$GatewayDir = Join-Path $ProjectRoot 'gateway'
$ChaincodeDir = Join-Path $ProjectRoot 'chaincode'

Write-Host '=== Fabric Supply Chain Setup ===' -ForegroundColor Cyan

if (-not $SkipNetwork) {
    Write-Host ''
    Write-Host 'Step 1: Start Fabric network in WSL (Docker must be running)' -ForegroundColor Yellow
    Write-Host '  wsl bash /mnt/d/BlockChain/start-test-network.sh'
    Write-Host ''
    $continue = Read-Host 'Press Enter after the network is up (or type skip to continue without network)'
    if ($continue -eq 'skip') {
        Write-Host 'Skipping network check...'
    }
}

Write-Host ''
Write-Host 'Step 2: Installing gateway dependencies...' -ForegroundColor Yellow
Push-Location $GatewayDir
npm install
Pop-Location

Write-Host ''
Write-Host 'Step 3: Installing chaincode dependencies...' -ForegroundColor Yellow
Push-Location $ChaincodeDir
npm install
Pop-Location

Write-Host ''
Write-Host 'Step 4: Creating wallet identities...' -ForegroundColor Yellow
Push-Location $GatewayDir
npm run enroll
Pop-Location

Write-Host ''
Write-Host '=== Setup complete ===' -ForegroundColor Green
Write-Host 'Start the gateway:' -ForegroundColor Green
Write-Host "  cd $GatewayDir"
Write-Host '  npm start'
Write-Host ''
Write-Host 'Open http://localhost:3000 in your browser' -ForegroundColor Green
