$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\text-tests.exe'
if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'build.ps1') -TextTest
if (-not (Test-Path -LiteralPath $exe)) { throw "Text test executable was not built" }
& $exe
if ($LASTEXITCODE -ne 0) { throw "Text tests failed with exit code $LASTEXITCODE" }
Write-Output 'TEXT_TEST_PASS'
