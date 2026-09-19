$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $repo 'build\msf-notepad.exe'
$fixtureDir = Join-Path $repo 'tests\fixtures'
$fixture = Join-Path $fixtureDir 'round trip spaced.txt'
New-Item -ItemType Directory -Path $fixtureDir -Force | Out-Null
$original = "Ol$([char]0xE1) $([char]::ConvertFromUtf32(0x1F600))`r`nlinha dois"
$changed = "Conte$([char]0xFA)do salvo $([char]0x03A9) $([char]::ConvertFromUtf32(0x1F600))`r`nsegunda linha"
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($fixture, $original, $utf8)

Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class MsfNativeTest {
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, uint msg, IntPtr wp, IntPtr lp);
  [DllImport("user32.dll", EntryPoint="SetWindowTextW", CharSet=CharSet.Unicode)] public static extern bool SetWindowText(IntPtr h, string text);
  [DllImport("user32.dll", EntryPoint="GetWindowTextW", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder text, int count);
  [DllImport("user32.dll")] public static extern int GetDlgCtrlID(IntPtr h);
}
'@

function Wait-Window([string]$class, [string]$title, [int]$timeoutMs = 3000) {
    $end = [Environment]::TickCount + $timeoutMs
    do {
        $h = [MsfNativeTest]::FindWindow($class, $title)
        if ($h -ne [IntPtr]::Zero) { return $h }
        Start-Sleep -Milliseconds 25
    } while ([Environment]::TickCount -lt $end)
    throw "Window not found: $class / $title"
}

function Get-WindowText([IntPtr]$h) {
    $sb = New-Object System.Text.StringBuilder 4096
    [void][MsfNativeTest]::GetWindowText($h, $sb, $sb.Capacity)
    return $sb.ToString()
}

function Open-Through-Ui([string]$path) {
    $main = Wait-Window 'MSFNotepad' 'MSF Notepad'
    if (-not [MsfNativeTest]::PostMessage($main, 0x111, [IntPtr]1002, [IntPtr]::Zero)) { throw 'Open command post failed' }
    $prompt = Wait-Window 'MSFPath' 'Open file'
    $pathEdit = [MsfNativeTest]::FindWindowEx($prompt, [IntPtr]::Zero, 'EDIT', $null)
    if ($pathEdit -eq [IntPtr]::Zero) { throw 'Path edit not found' }
    if (-not [MsfNativeTest]::SetWindowText($pathEdit, $path)) { throw 'Path SetWindowText failed' }
    if ((Get-WindowText $pathEdit) -ne $path) { throw 'Path entry was not visible in the native EDIT' }
    $okButton = [MsfNativeTest]::FindWindowEx($prompt, [IntPtr]::Zero, 'BUTTON', 'OK')
    if ($okButton -eq [IntPtr]::Zero) { throw 'OK button not found' }
    if ([MsfNativeTest]::GetDlgCtrlID($okButton) -ne 3002) { throw 'OK button id mismatch' }
    [void][MsfNativeTest]::SendMessage($okButton, 0xF5, [IntPtr]::Zero, [IntPtr]::Zero)
    $end = [Environment]::TickCount + 3000
    do {
        if ([MsfNativeTest]::FindWindow('MSFPath', 'Open file') -eq [IntPtr]::Zero) { return $main }
        Start-Sleep -Milliseconds 25
    } while ([Environment]::TickCount -lt $end)
    throw "Open prompt remained after OK; main title: $(Get-WindowText $main)"
}

& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'build.ps1') | Out-Host
$p = Start-Process -FilePath $exe -PassThru
try {
    $main = Open-Through-Ui $fixture
    $edit = [MsfNativeTest]::FindWindowEx($main, [IntPtr]::Zero, 'EDIT', $null)
    $text = Get-WindowText $edit
    if ($text -ne $original) { throw "Opened text mismatch: [$text]" }
    [void][MsfNativeTest]::SetWindowText($edit, $changed)
    if (-not [MsfNativeTest]::PostMessage($main, 0x111, [IntPtr]1003, [IntPtr]::Zero)) { throw 'Save command post failed' }
    Start-Sleep -Milliseconds 300
    if ([System.IO.File]::ReadAllText($fixture, $utf8) -ne $changed) { throw 'Saved text mismatch' }
    [void][MsfNativeTest]::PostMessage($main, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)
    if (-not $p.WaitForExit(3000)) { throw 'Editor did not exit after clean close' }
    Write-Output 'FILE_ROUNDTRIP_PASS'
} finally {
    if ($p -and -not $p.HasExited) { $p | Stop-Process -Force }
}
