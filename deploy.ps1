param(
    [string]$Message = "Deploy portfolio v2",
    [switch]$Rebuild
)

# 1. Test HTTPS reachability (avoids false alarms when ICMP ping is blocked)
try {
    Invoke-WebRequest -Uri "https://github.com" -Method Head -TimeoutSec 10 -UseBasicParsing | Out-Null
} catch {
    Write-Host "Cannot reach GitHub over HTTPS. Reconnect your Wi-Fi/hotspot and run .\deploy.ps1 again." -ForegroundColor Red
    exit 1
}

# 2. Build _site only if missing or -Rebuild is passed
if ($Rebuild -or -not (Test-Path "_site\index.html")) {
    quarto render
    if (-not (Test-Path "_site\index.html")) {
        Write-Error "Build failed: _site\index.html not found."
        exit 1
    }
}

# 3. Sync source files to main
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
    Write-Host "Push interrupted. Check your connection and run .\deploy.ps1 again." -ForegroundColor Red
    exit 1
}

Write-Host "Push complete! Waiting 15s to check live URL..." -ForegroundColor Cyan
Start-Sleep -Seconds 15

try {
    $res = Invoke-WebRequest -Uri "https://nicholasmile.github.io/malik_kolade.github.io/index.html" -UseBasicParsing
    Write-Host "LIVE STATUS: $($res.StatusCode) OK -> https://nicholasmile.github.io/malik_kolade.github.io/" -ForegroundColor Green
} catch {
    Write-Host "Pushed to GitHub! GitHub Pages may take ~60 seconds to finish building." -ForegroundColor Yellow
}
