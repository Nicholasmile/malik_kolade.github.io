param([string]$Message = "Update portfolio site")

quarto render
if (-not (Test-Path "_site\index.html")) {
    Write-Error "Build failed: _site\index.html not found."
    exit 1
}

git add .
if (git status --porcelain) {
    git commit -m $Message
    git push origin main
}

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

Remove-Item $tmp -Recurse -Force
Write-Host "Deployed to https://nicholasmile.github.io/malik_kolade.github.io/" -ForegroundColor Green
