$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\msf-notepad.exe'

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MsfLayoutTest {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int left; public int top; public int right; public int bottom; }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
  [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
}
'@

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'build.ps1') | Out-Host
$p = Start-Process -FilePath $exe -PassThru
try {
    $end = [Environment]::TickCount + 3000
    do {
        $main = [MsfLayoutTest]::FindWindow('MSFNotepad', 'MSF Notepad')
        if ($main -ne [IntPtr]::Zero) { break }
        Start-Sleep -Milliseconds 25
    } while ([Environment]::TickCount -lt $end)
    if ($main -eq [IntPtr]::Zero) { throw 'Main window was not created' }
    $edit = [MsfLayoutTest]::FindWindowEx($main, [IntPtr]::Zero, 'EDIT', $null)
    if ($edit -eq [IntPtr]::Zero) { throw 'EDIT control was not created' }
    $mainRect = New-Object MsfLayoutTest+RECT
    $editRect = New-Object MsfLayoutTest+RECT
    if (-not [MsfLayoutTest]::GetClientRect($main, [ref]$mainRect)) { throw 'GetClientRect failed' }
    if (-not [MsfLayoutTest]::GetWindowRect($edit, [ref]$editRect)) { throw 'GetWindowRect failed' }
    $mainWidth = $mainRect.right - $mainRect.left
    $mainHeight = $mainRect.bottom - $mainRect.top
    $editWidth = $editRect.right - $editRect.left
    $editHeight = $editRect.bottom - $editRect.top
    [pscustomobject]@{MainClientWidth=$mainWidth; MainClientHeight=$mainHeight; EditWidth=$editWidth; EditHeight=$editHeight; EditVisible=[MsfLayoutTest]::IsWindowVisible($edit); EditEnabled=[MsfLayoutTest]::IsWindowEnabled($edit)} | Format-List
    if ($editWidth -le 0 -or $editHeight -le 0) { throw "EDIT has invalid dimensions: ${editWidth}x${editHeight}" }
    if (-not [MsfLayoutTest]::IsWindowVisible($edit)) { throw 'EDIT is not visible' }
    if (-not [MsfLayoutTest]::IsWindowEnabled($edit)) { throw 'EDIT is not enabled' }
    [void][MsfLayoutTest]::PostMessage($main, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)
    if (-not $p.WaitForExit(3000)) { throw 'Editor did not exit' }
    Write-Output 'EDIT_LAYOUT_PASS'
} finally {
    if ($p -and -not $p.HasExited) { $p | Stop-Process -Force }
}
