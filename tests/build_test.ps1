$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\minimal.exe'
if (Test-Path -LiteralPath $exe) { Remove-Item -LiteralPath $exe -Force }
$build = Join-Path $repo 'build.ps1'
if (-not (Test-Path -LiteralPath $build)) {
    throw "build.ps1 is not implemented yet"
}
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $build -Minimal
if (-not (Test-Path -LiteralPath $exe)) { throw "Build did not produce $exe" }
Write-Output "BUILD_TEST_PASS $exe"
