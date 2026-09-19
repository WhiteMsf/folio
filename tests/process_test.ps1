$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\msf-notepad.exe'

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MsfProcessTest {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int height, bool repaint);
}
'@

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'build.ps1') | Out-Host
$p = Start-Process -FilePath $exe -PassThru
try {
    $end = [Environment]::TickCount + 3000
    do {
        $main = [MsfProcessTest]::FindWindow('MSFNotepad', 'MSF Notepad')
        if ($main -ne [IntPtr]::Zero) { break }
        Start-Sleep -Milliseconds 25
    } while ([Environment]::TickCount -lt $end)
    if ($main -eq [IntPtr]::Zero) { throw 'Main window was not created' }
    if (-not [MsfProcessTest]::MoveWindow($main, 100, 100, 1100, 700, $true)) { throw 'Resize failed' }
    if (-not [MsfProcessTest]::PostMessage($main, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)) { throw 'Close post failed' }
    if (-not $p.WaitForExit(3000)) { throw 'Process did not exit' }
    if ($p.ExitCode -ne 0) { throw "Unexpected exit code: $($p.ExitCode)" }
    Write-Output 'PROCESS_TEST_PASS'
} finally {
    if ($p -and -not $p.HasExited) { $p | Stop-Process -Force }
}
