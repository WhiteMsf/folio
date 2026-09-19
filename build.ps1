param(
    [switch]$Minimal,
    [switch]$TextTest
)

$ErrorActionPreference = 'Stop'
$repo = $PSScriptRoot
$nasm = Join-Path $repo 'tools\nasm\nasm.exe'
$lld = 'C:\Program Files\LLVM\bin\lld-link.exe'
$sdk = 'C:\Program Files (x86)\Windows Kits\10\Lib\10.0.26100.0\um\x64'
$kernel32 = Join-Path $sdk 'kernel32.lib'
$user32 = Join-Path $sdk 'User32.lib'
$build = Join-Path $repo 'build'

foreach ($path in @($nasm, $lld, $kernel32, $user32)) {
    if (-not (Test-Path -LiteralPath $path)) { throw "Required build tool or library not found: $path" }
}
New-Item -ItemType Directory -Path $build -Force | Out-Null

function Invoke-Tool([string]$file, [string[]]$arguments) {
    & $file @arguments
    if ($LASTEXITCODE -ne 0) { throw "Tool failed ($LASTEXITCODE): $file" }
}

if ($Minimal) {
    $obj = Join-Path $build 'minimal.obj'
    $exe = Join-Path $build 'minimal.exe'
    Invoke-Tool $nasm @('-f','win64',(Join-Path $repo 'tests\minimal.asm'),'-o',$obj)
    Invoke-Tool $lld @('/subsystem:console','/entry:Start','/nodefaultlib','/machine:x64',('/out:' + $exe),$obj,$kernel32)
    Write-Output "Built $exe"
    exit 0
}

if ($TextTest) {
    $textObj = Join-Path $build 'text.obj'
    $testObj = Join-Path $build 'text_tests.obj'
    $exe = Join-Path $build 'text-tests.exe'
    Invoke-Tool $nasm @('-f','win64',(Join-Path $repo 'src\text.asm'),'-o',$textObj)
    Invoke-Tool $nasm @('-f','win64',(Join-Path $repo 'tests\text_tests.asm'),'-o',$testObj)
    Invoke-Tool $lld @('/subsystem:console','/entry:Start','/nodefaultlib','/machine:x64',('/out:' + $exe),$testObj,$textObj,$kernel32)
    Write-Output "Built $exe"
    exit 0
}

$textObj = Join-Path $build 'text.obj'
$titleObj = Join-Path $build 'title.obj'
$mainObj = Join-Path $build 'main.obj'
$exe = Join-Path $build 'msf-notepad.exe'
Invoke-Tool $nasm @('-f','win64',(Join-Path $repo 'src\text.asm'),'-o',$textObj)
Invoke-Tool $nasm @('-f','win64',(Join-Path $repo 'src\title.asm'),'-o',$titleObj)
Invoke-Tool $nasm @('-f','win64',(Join-Path $repo 'src\main.asm'),'-o',$mainObj)
Invoke-Tool $lld @('/subsystem:windows','/entry:Start','/nodefaultlib','/machine:x64','/dynamicbase:no','/highentropyva:no',('/out:' + $exe),$mainObj,$titleObj,$textObj,$kernel32,$user32)
Write-Output "Built $exe"
