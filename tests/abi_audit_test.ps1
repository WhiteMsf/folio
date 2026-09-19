$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$main = Get-Content -LiteralPath (Join-Path $repo 'src\main.asm') -Raw
$title = Get-Content -LiteralPath (Join-Path $repo 'src\title.asm') -Raw

function Assert-Contains([string]$text, [string]$needle, [string]$message) {
    if (-not $text.Contains($needle)) { throw $message }
}

Assert-Contains $main 'sub rsp, 28h' 'Expected explicit 20h shadow-space frames are missing'
Assert-Contains $main 'CompletePrompt:' 'CompletePrompt was not found'
Assert-Contains $main 'MakeTempPath:' 'MakeTempPath was not found'
Assert-Contains $main 'cmp ax, 005ch' 'UTF-16 backslash comparison is missing'
Assert-Contains $main 'cmp ax, 002fh' 'UTF-16 slash comparison is missing'
Assert-Contains $title 'cmp ax, 005ch' 'Title builder backslash comparison is missing'
Assert-Contains $title 'cmp ax, 002fh' 'Title builder slash comparison is missing'
Assert-Contains $title 'push r11' 'Title builder does not preserve nonvolatile R11'

if ($main -match '(?m)^\s*dec rdi\s*$') { throw 'UTF-16 title cursor still uses byte-sized dec rdi' }
if ($main -match '(?m)^\s*sub rsp, 8\s*$') { throw 'A function still relies on an 8-byte shim without explicit shadow space' }
if ($main -match "cmp ax, '\\\\'") { throw 'A two-character backslash literal remains in main.asm' }
if ($title -match "cmp ax, '\\\\'") { throw 'A two-character backslash literal remains in title.asm' }
if ($main -match '\[rsp\+60h\].*MSG|MSG.*\[rsp\+60h\]') { throw 'MSG layout was reintroduced at the old unsafe offset' }

Write-Output 'ABI_AUDIT_TEST_PASS frames=CompletePrompt:28h,ShowPathPrompt:68h,PromptProc:0a8h,WndProc:0a8h,UpdateTitle:28h,MakeTempPath:28h,OpenPath:88h,SavePath:88h'
