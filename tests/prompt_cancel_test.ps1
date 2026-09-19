$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\msf-notepad.exe'

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MsfCancelTest {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
}
'@

function Wait-Window([string]$class, [string]$title, [int]$timeoutMs = 3000) {
    $end = [Environment]::TickCount + $timeoutMs
    do {
        $h = [MsfCancelTest]::FindWindow($class, $title)
        if ($h -ne [IntPtr]::Zero) { return $h }
        Start-Sleep -Milliseconds 25
    } while ([Environment]::TickCount -lt $end)
    throw "Window not found: $class / $title"
}

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'build.ps1') | Out-Host
$p = Start-Process -FilePath $exe -PassThru
try {
    $main = Wait-Window 'MSFNotepad' 'MSF Notepad'
    [void][MsfCancelTest]::PostMessage($main, 0x111, [IntPtr]1002, [IntPtr]::Zero)
    $prompt = Wait-Window 'MSFPath' 'Open file'
    $cancel = [MsfCancelTest]::FindWindowEx($prompt, [IntPtr]::Zero, 'BUTTON', 'Cancel')
    if ($cancel -eq [IntPtr]::Zero) { throw 'Cancel button not found' }
    if ([MsfCancelTest]::GetDlgCtrlID($cancel) -ne 3003) { throw 'Cancel button id mismatch' }
    [void][MsfCancelTest]::SendMessage($cancel, 0xF5, [IntPtr]::Zero, [IntPtr]::Zero)
    $end = [Environment]::TickCount + 3000
    do {
        if ([MsfCancelTest]::FindWindow('MSFPath', 'Open file') -eq [IntPtr]::Zero) { break }
        Start-Sleep -Milliseconds 25
    } while ([Environment]::TickCount -lt $end)
    if ([MsfCancelTest]::FindWindow('MSFPath', 'Open file') -ne [IntPtr]::Zero) { throw 'Prompt remained after cancel' }
    [void][MsfCancelTest]::PostMessage($main, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)
    if (-not $p.WaitForExit(3000)) { throw 'Editor did not exit after cancel' }
    Write-Output 'PROMPT_CANCEL_PASS'
} finally {
    if ($p -and -not $p.HasExited) { $p | Stop-Process -Force }
}
