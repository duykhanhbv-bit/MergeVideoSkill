@echo off
setlocal

set "SRC=%~dp0skills\merge-videos"
set "DST=%USERPROFILE%\.codex\skills\merge-videos"
set "TOOLS_SRC=%~dp0_tools\npm-ffmpeg"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& { $ErrorActionPreference='Stop'; $src=$env:SRC; $dst=$env:DST; $toolsSrc=$env:TOOLS_SRC; if (!(Test-Path -LiteralPath $src)) { throw ('Skill source not found: ' + $src) }; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dst) | Out-Null; if (Test-Path -LiteralPath $dst) { $bak = $dst + '.bak_' + (Get-Date -Format 'yyyyMMdd_HHmmss'); Move-Item -LiteralPath $dst -Destination $bak; Write-Host ('Backup existing skill: ' + $bak) }; Copy-Item -LiteralPath $src -Destination $dst -Recurse -Force; if (Test-Path -LiteralPath $toolsSrc) { $toolsDst = Join-Path $dst '_tools\npm-ffmpeg'; New-Item -ItemType Directory -Force -Path (Split-Path -Parent $toolsDst) | Out-Null; Copy-Item -LiteralPath $toolsSrc -Destination $toolsDst -Recurse -Force; Write-Host ('Installed bundled ffmpeg tools: ' + $toolsDst) }; Write-Host ('Installed skill: ' + $dst); Write-Host 'Restart Codex or start a new session so the skill metadata is loaded.' }"

if errorlevel 1 (
  echo.
  echo Install failed.
  pause
  exit /b 1
)

echo.
echo Done.
pause
