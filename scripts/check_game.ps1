[CmdletBinding()]
param(
  [switch]$BuildWeb,
  [switch]$Browser,
  [string]$Flutter = 'C:\src\flutter\bin\flutter.bat'
)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$appRoot = Join-Path $projectRoot 'daayakattai_app'
$python = Join-Path $projectRoot 'venv/Scripts/python.exe'
if (!(Test-Path -LiteralPath $Flutter)) { throw "Flutter not found: $Flutter. Supply -Flutter with its path." }
if ($Browser) {
  if (!(Test-Path -LiteralPath $python)) { throw 'Project Python venv is required for browser checks.' }
  if (!(Test-Path -LiteralPath (Join-Path $appRoot 'build/web/index.html'))) { throw 'Build the web release before browser checks.' }
  $response = Invoke-WebRequest -Uri 'http://localhost:8765/' -UseBasicParsing -TimeoutSec 5
  if ($response.StatusCode -ne 200) { throw 'Start scripts/serve_game.ps1 before browser checks.' }
}
$reportDir = Join-Path $projectRoot 'docs/qa'
New-Item -ItemType Directory -Path $reportDir -Force | Out-Null
$report = Join-Path $reportDir ('game-check-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + '.log')
Start-Transcript -Path $report | Out-Null
try {
  Push-Location -LiteralPath $projectRoot
  try {
    Write-Host ('Started UTC: ' + [DateTime]::UtcNow.ToString('o'))
    & git rev-parse HEAD | ForEach-Object { Write-Host $_ }
    & git status --short | ForEach-Object { Write-Host $_ }
  } finally { Pop-Location }
  Push-Location -LiteralPath $appRoot
  try {
    & $Flutter analyze --no-pub --no-fatal-infos | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw 'Analyzer failed.' }
    $tests = @(
      'four_player_complete_game_test', 'four_player_full_ui_test', 'victory_audio_test',
      'player_identity_test', 'invitation_flow_test', 'startup_navigation_test',
      'redesign_flow_test', 'automatic_turn_flow_test', 'exact_finish_selection_test',
      'confirmed_rules_test', 'dice_stick_test', 'daayakattai_ui_integration_test',
      'team_modes_and_shared_pool_test',
      'daayakattai_engine_test', 'daayakattai_motion_rules_test', 'daayakattai_storage_test',
      'daayakattai_single_player_e2e_test', 'daayakattai_e2e_stress_test'
    ) | ForEach-Object { "test/$_.dart" }
    & $Flutter test --no-pub @tests | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw 'Regression tests failed.' }
    if ($BuildWeb) {
      & $Flutter build web --no-pub --no-wasm-dry-run --no-web-resources-cdn | ForEach-Object { Write-Host $_ }
      if ($LASTEXITCODE -ne 0) { throw 'Web release build failed.' }
    }
  } finally { Pop-Location }
  if ($Browser) {
    & $python (Join-Path $PSScriptRoot 'browser_identity_check.py') | ForEach-Object { Write-Host $_ }
    if ($LASTEXITCODE -ne 0) { throw 'Browser invitation check failed.' }
  }
  Write-Host 'Selected checks passed. Physical-device, live networking and voice checks are separate.'
} finally {
  Stop-Transcript | Out-Null
  Write-Host "Evidence: $report"
}
