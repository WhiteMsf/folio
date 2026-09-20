$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$fixtureRoot = Join-Path $repo ("tests\fixtures\io-safety-{0}-{1}" -f $PID, ([guid]::NewGuid().ToString('N')))
$accent = [char]0xE1
$emoji = [char]::ConvertFromUtf32(0x1F600)
$destination = Join-Path $fixtureRoot ("destino {0} {1}.txt" -f $accent, $emoji)
$candidate = Join-Path $fixtureRoot 'MSF-safe-candidate.tmp'
$missingDestination = Join-Path $fixtureRoot 'missing-directory\destino.txt'
$original = [System.Text.Encoding]::UTF8.GetBytes(("conte" + [char]0xFA + "do original`r`n"))
$replacement = [System.Text.Encoding]::UTF8.GetBytes(("conte" + [char]0xFA + "do novo " + $emoji + "`r`n"))

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

public static class MsfIoNative {
  public const uint GENERIC_READ = 0x80000000;
  public const uint GENERIC_WRITE = 0x40000000;
  public const uint OPEN_EXISTING = 3;
  public const uint CREATE_ALWAYS = 2;
  public const uint FILE_ATTRIBUTE_NORMAL = 0x80;
  public const uint MOVEFILE_REPLACE_EXISTING = 1;
  public const uint MOVEFILE_WRITE_THROUGH = 8;
  public static readonly IntPtr INVALID_HANDLE_VALUE = new IntPtr(-1);

  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern IntPtr CreateFile(string name, uint access, uint share, IntPtr security, uint disposition, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool WriteFile(IntPtr handle, byte[] buffer, uint count, out uint written, IntPtr overlapped);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool FlushFileBuffers(IntPtr handle);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool CloseHandle(IntPtr handle);
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern bool MoveFileEx(string existingName, string newName, uint flags);
  [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
  public static extern bool DeleteFile(string name);
}
'@

function Assert-True([bool]$condition, [string]$message) {
    if (-not $condition) { throw $message }
}

function Invoke-SafeCandidate([string]$source, [string]$destinationPath, [byte[]]$bytes, [uint32]$requestedBytes) {
    $handle = [MsfIoNative]::CreateFile($source, [MsfIoNative]::GENERIC_WRITE, 0, [IntPtr]::Zero, [MsfIoNative]::CREATE_ALWAYS, [MsfIoNative]::FILE_ATTRIBUTE_NORMAL, [IntPtr]::Zero)
    Assert-True ($handle -ne [MsfIoNative]::INVALID_HANDLE_VALUE) "CreateFile failed for candidate: $source"
    $writeOk = $false
    $flushOk = $false
    $closeOk = $false
    $written = 0
    try {
        $writeOk = [MsfIoNative]::WriteFile($handle, $bytes, $requestedBytes, [ref]$written, [IntPtr]::Zero)
        if ($writeOk -and $written -eq $bytes.Length) {
            $flushOk = [MsfIoNative]::FlushFileBuffers($handle)
        }
    } finally {
        $closeOk = [MsfIoNative]::CloseHandle($handle)
    }
    if (-not ($writeOk -and $written -eq $bytes.Length -and $flushOk -and $closeOk)) {
        [void][MsfIoNative]::DeleteFile($source)
        return $false
    }
    $moveOk = [MsfIoNative]::MoveFileEx($source, $destinationPath, [MsfIoNative]::MOVEFILE_REPLACE_EXISTING -bor [MsfIoNative]::MOVEFILE_WRITE_THROUGH)
    if (-not $moveOk) {
        [void][MsfIoNative]::DeleteFile($source)
        return $false
    }
    return $true
}

New-Item -ItemType Directory -Path $fixtureRoot -Force | Out-Null
try {
    [System.IO.File]::WriteAllBytes($destination, $original)

    # A locked destination makes replacement fail. The original must survive
    # and the candidate must be removed.
    $lock = [MsfIoNative]::CreateFile($destination, [MsfIoNative]::GENERIC_READ -bor [MsfIoNative]::GENERIC_WRITE, 0, [IntPtr]::Zero, [MsfIoNative]::OPEN_EXISTING, [MsfIoNative]::FILE_ATTRIBUTE_NORMAL, [IntPtr]::Zero)
    Assert-True ($lock -ne [MsfIoNative]::INVALID_HANDLE_VALUE) 'Could not lock destination fixture'
    try {
        $committed = Invoke-SafeCandidate $candidate $destination $replacement ([uint32]$replacement.Length)
        Assert-True (-not $committed) 'Locked replacement unexpectedly succeeded'
        Assert-True (-not (Test-Path -LiteralPath $candidate)) 'Candidate remained after replacement failure'
    } finally {
        [void][MsfIoNative]::CloseHandle($lock)
    }
    Assert-True ([System.Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($destination), $original)) 'Original changed after replacement failure'

    # Request only one byte from a larger buffer. The written-count check must
    # reject the candidate before replacement and remove it.
    $partial = Invoke-SafeCandidate $candidate $destination $replacement 1
    Assert-True (-not $partial) 'Partial write was accepted'
    Assert-True ([System.Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($destination), $original)) 'Original changed after partial write'
    Assert-True (-not (Test-Path -LiteralPath $candidate)) 'Candidate remained after partial write'

    # A destination whose parent does not exist must fail without leaving the
    # temporary candidate behind.
    $invalid = Invoke-SafeCandidate $candidate $missingDestination $replacement ([uint32]$replacement.Length)
    Assert-True (-not $invalid) 'Invalid destination unexpectedly succeeded'
    Assert-True (-not (Test-Path -LiteralPath $candidate)) 'Candidate remained after invalid destination'

    # Confirm the successful native sequence after the failure cases.
    $success = Invoke-SafeCandidate $candidate $destination $replacement ([uint32]$replacement.Length)
    Assert-True $success 'Valid replacement failed'
    Assert-True ([System.Linq.Enumerable]::SequenceEqual([System.IO.File]::ReadAllBytes($destination), $replacement)) 'Successful replacement content mismatch'
    Write-Output 'IO_SAFETY_TEST_PASS partial_write=guarded locked_replace=preserved invalid_destination=cleaned success=verified'
} finally {
    if (Test-Path -LiteralPath $fixtureRoot) {
        Remove-Item -LiteralPath $fixtureRoot -Recurse -Force
    }
}
