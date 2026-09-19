$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$nasm = Join-Path $repo 'tools\nasm\nasm.exe'
$lld = 'C:\Program Files\LLVM\bin\lld-link.exe'
$sdk = 'C:\Program Files (x86)\Windows Kits\10\Lib\10.0.26100.0\um\x64'
$kernel32 = Join-Path $sdk 'kernel32.lib'
$build = Join-Path $repo 'build'
$obj = Join-Path $build 'title_tests.obj'
$exe = Join-Path $build 'title-tests.exe'

foreach ($path in @($nasm, $lld, $kernel32, (Join-Path $build 'title.obj'))) {
    if (-not (Test-Path -LiteralPath $path)) { throw "Required tool or object not found: $path" }
}

& $nasm -f win64 (Join-Path $repo 'tests\title_tests.asm') -o $obj
if ($LASTEXITCODE -ne 0) { throw "NASM failed: $LASTEXITCODE" }
& $lld /subsystem:console /entry:Start /nodefaultlib /machine:x64 ("/out:" + $exe) $obj (Join-Path $build 'title.obj') $kernel32
if ($LASTEXITCODE -ne 0) { throw "lld-link failed: $LASTEXITCODE" }
& $exe
if ($LASTEXITCODE -ne 0) { throw "Title/path regression failed: $LASTEXITCODE" }
Write-Output 'TITLE_PATH_TEST_PASS'
