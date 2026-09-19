$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\msf-notepad.exe'
if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'build.ps1')
if (-not (Test-Path -LiteralPath $exe)) { throw "GUI executable was not built" }
Write-Output "GUI_BUILD_PASS $exe"
