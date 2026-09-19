$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\msf-notepad.exe'
$readobj = 'C:\Program Files\LLVM\bin\llvm-readobj.exe'
if (-not (Test-Path -LiteralPath $readobj)) { throw "llvm-readobj not found: $readobj" }
if (-not (Test-Path -LiteralPath $exe)) { throw "Executable not found: $exe" }
$headers = & $readobj --file-headers $exe | Out-String
$imports = & $readobj --coff-imports $exe | Out-String
if ($headers -notmatch 'IMAGE_FILE_MACHINE_AMD64') { throw 'PE machine is not AMD64' }
if ($headers -notmatch 'IMAGE_SUBSYSTEM_WINDOWS_GUI') { throw 'PE subsystem is not Windows GUI' }
$dlls = [regex]::Matches($imports, 'Name: ([^\r\n]+)') | ForEach-Object { $_.Groups[1].Value }
$unexpected = $dlls | Where-Object { $_ -notin @('KERNEL32.dll', 'USER32.dll') }
if ($unexpected) { throw "Unexpected runtime imports: $($unexpected -join ', ')" }
if ($imports -match '(?i)msvcrt|ucrt|vcruntime|api-ms-win-crt') { throw 'CRT import detected' }
$size = (Get-Item -LiteralPath $exe).Length
Write-Output "PE_TEST_PASS size=$size imports=$($dlls -join ',')"
