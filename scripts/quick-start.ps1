# Simple PowerShell script to start Fabric network
$ErrorActionPreference = 'SilentlyContinue'

# Check Docker is running
docker version --format '{{.Server.Version}}' 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Docker Desktop is not running. Please start Docker Desktop first." -ForegroundColor Red
    exit 1
}

Write-Host "=== Starting Fabric Network ===" -ForegroundColor Cyan

# Start all containers
docker compose -f "D:\BlockChain\fabric-supply-chain\network\docker-testnet.yaml" up -d --remove-orphans

Write-Host "Waiting 30s for containers..." -ForegroundColor Yellow
Start-Sleep 30

# Check containers
docker ps --format '{{.Names}}\t{{.Status}}' | Select-String "peer0|orderer"