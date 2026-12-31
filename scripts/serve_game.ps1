param([switch]$Rebuild)
$projectRoot = Split-Path -Parent $PSScriptRoot
$appRoot = Join-Path $projectRoot 'daayakattai_app'
$webRoot = Join-Path $appRoot 'build/web'
if ($Rebuild -or !(Test-Path -LiteralPath (Join-Path $webRoot 'index.html'))) {
  Push-Location -LiteralPath $appRoot
  try {
    & C:\src\flutter\bin\flutter.bat build web --no-wasm-dry-run --no-web-resources-cdn
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  } finally { Pop-Location }
}
Write-Host 'Open http://localhost:8765 — press Ctrl+C here to stop the preview.'
& (Join-Path $projectRoot 'venv/Scripts/python.exe') -m http.server 8765 --bind 127.0.0.1 --directory $webRoot
