# Deploys the FOLIO backend to a Hugging Face Space (Docker SDK).
# 1. Create an EMPTY Docker Space on huggingface.co first (see chat instructions).
# 2. Edit the two variables below.
# 3. Run:  powershell -ExecutionPolicy Bypass -File .\deploy-hf.ps1
# When git asks for credentials: username = your HF username,
# password = an HF access token with WRITE scope (huggingface.co/settings/tokens).

# ===== EDIT THESE TWO =====
$HF_USER = "your-hf-username"
$SPACE   = "FOLIO-Clothing-Aggregator"
# ==========================

$ErrorActionPreference = "Stop"
$src  = $PSScriptRoot
$work = Join-Path $env:TEMP "hf-space-$SPACE"

Write-Host "Cloning empty Space..." -ForegroundColor Cyan
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
git clone "https://huggingface.co/spaces/$HF_USER/$SPACE" $work
if (-not (Test-Path $work)) { throw "Clone failed - check the Space exists and the name is exact." }

Set-Location $work
git lfs install

Write-Host "Copying backend files..." -ForegroundColor Cyan
Copy-Item "$src\Dockerfile"          .
Copy-Item "$src\requirements.txt"    .
Copy-Item "$src\clothing_scraper.py" .
Copy-Item "$src\ml_scraper.py"       .
Copy-Item "$src\backend"             . -Recurse
if (Test-Path ".\backend\__pycache__") { Remove-Item -Recurse -Force ".\backend\__pycache__" }
New-Item -ItemType Directory -Force data | Out-Null
Copy-Item "$src\data\products.db"    data\

# Track the database with Git LFS (HF rejects non-LFS files over 10 MB)
"*.db filter=lfs diff=lfs merge=lfs -text" | Out-File -Encoding ascii .gitattributes

# Hugging Face Space config (frontmatter) + minimal README
$readme = @"
---
title: FOLIO Clothing Aggregator
colorFrom: blue
colorTo: indigo
sdk: docker
app_port: 7860
pinned: false
---

# FOLIO Backend

FastAPI backend for the FOLIO clothing aggregator. Built from a Dockerfile.
"@
$readme | Out-File -Encoding ascii README.md

git lfs track "*.db"
git add -A
git commit -m "Deploy FOLIO backend"

Write-Host "Pushing to Hugging Face (you'll be asked for username + WRITE token)..." -ForegroundColor Cyan
git push

Write-Host "Done. Your app will build at: https://$HF_USER-$($SPACE.ToLower()).hf.space" -ForegroundColor Green
