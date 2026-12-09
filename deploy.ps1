param([string]$Message = "Update portfolio content")

# 1. Check internet connectivity over HTTPS
try {
    Invoke-WebRequest -Uri "https://github.com" -Method Head -TimeoutSec 10 -UseBasicParsing | Out-Null
} catch {
    Write-Host "Cannot reach GitHub over HTTPS. Reconnect and run .\deploy.ps1 again." -ForegroundColor Red
    exit 1
}

# 2. Render fresh HTML from your latest .qmd and CSS edits
quarto render
if (-not (Test-Path "_site\index.html")) {
    Write-Error "Build failed: check the Quarto error above before deploying."
    exit 1
}

# 3. Push source files to main
git add .
if (git status --porcelain) {
    git commit -m $Message
    git push origin main
}

# 4. Push compiled _site/ to gh-pages
$tmp = Join-Path $env:TEMP "gh_pages_deploy"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $tmp | Out-Null
Copy-Item -Path "_site\*" -Destination $tmp -Recurse -Force
New-Item -Path (Join-Path $tmp ".nojekyll") -ItemType File -Force | Out-Null

git -C $tmp init -b main
git -C $tmp config user.name "Nicholasmile"
git -C $tmp config user.email "thaonlykolademalik@gmail.com"
git -C $tmp add -A
git -C $tmp commit -m $Message
git -C $tmp push --force https://github.com/Nicholasmile/malik_kolade.github.io.git main:gh-pages
$pushExit = $LASTEXITCODE

Remove-Item $tmp -Recurse -Force

if ($pushExit -ne 0) {
    Write-Host "Push interrupted. Run .\deploy.ps1 again once your connection stabilizes." -ForegroundColor Red
    exit 1
}

Write-Host "Deployed! Waiting 15s to verify live URL..." -ForegroundColor Cyan
Start-Sleep -Seconds 15

try {
    $res = Invoke-WebRequest -Uri "https://nicholasmile.github.io/malik_kolade.github.io/index.html" -UseBasicParsing
    Write-Host "LIVE STATUS: $($res.StatusCode) OK -> https://nicholasmile.github.io/malik_kolade.github.io/" -ForegroundColor Green
} catch {
    Write-Host "Pushed to GitHub! Pages will finish updating in ~60 seconds." -ForegroundColor Yellow
}
