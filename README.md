# MSF Notepad

Minimal native Windows x86-64 text editor prototype written in NASM Assembly. The first editor backend is the native Unicode `EDIT` control; the portable text layer is limited to the UTF-8/UTF-16 conversion needed at the file boundary.

## Build

From `D:\projects\msf-notepad`:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
```

Run the result with:

```powershell
.\build\msf-notepad.exe
```

The build uses portable NASM at `tools\nasm\nasm.exe`, LLVM `lld-link.exe`, and the Windows SDK x64 import libraries. `build.ps1` uses explicit paths and does not modify the system `PATH`.

## Dependencies

Runtime imports are limited to `KERNEL32.dll` and `USER32.dll`. The product has no CRT, libc, .NET, C++ runtime, GUI framework, or third-party Assembly runtime dependency.

## Current functionality

- Native GUI window titled `MSF Notepad`.
- Unicode multiline native edit control with selection, typing, and resizing.
- New, Open, Save, and Save As command paths.
- UTF-8 TXT reading and writing.
- Same-directory temporary-file save followed by flush, close, and replacement.
- Dirty indicator, filename title, discard confirmation, and user-visible file errors.

## Tests

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\build_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\text_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\process_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\edit_layout_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\prompt_cancel_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\title_path_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\abi_audit_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\pe_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\file_roundtrip_test.ps1
```

The build, text conversion, startup, resize, and clean-close tests pass in the current environment. The file round-trip harness currently reaches the native path prompt but cannot inject interactive text in this non-interactive desktop session; it remains intentionally red until the real UI path-entry flow is exercised. No visual desktop automation surface is available in this session.

The title/path regression is deterministic and exercises relative paths, both UTF-16 separators, a dirty title, an accented character, a supplementary-plane emoji, and the title-buffer capacity check. It tests the platform-independent title builder directly. The end-to-end GUI title check for a real Unicode-named file remains a manual validation item.

## Manual validation record

In an interactive Windows session, the basic file flow was manually validated: created `hello.txt`, typed `hello world`, saved it, cleared the editor, reopened the file, and recovered the original text. This manual result is recorded separately from the automated round-trip harness, which remains red because its synthetic path-entry injection is not valid in the current session.

Additional validation status: Unicode conversion (accented text and supplementary-plane emoji) passes in the independent text tests; prompt cancellation passes automatically; same-path replacement and failure cleanup are implemented but still require interactive I/O-failure validation. No result is claimed for a failure case that was not actually induced.

## PE configuration audit

The linker is invoked with `/dynamicbase:no` and `/highentropyva:no` because this hand-written image has no base relocation directory. The code and data references are RIP-relative (`default rel`), and `llvm-readobj --relocations` reports no relocation entries; therefore the image is not rebasing-capable and must not advertise ASLR. `NX_COMPAT` remains enabled.

The image also has no `.pdata` or exception directory. This is acceptable for the current no-CRT, no-SEH, no-C++-unwind strategy, but it is a documented limitation: Windows unwind-based stack walking and asynchronous exception recovery are not supported by this milestone. Adding unwind metadata solely to satisfy an inspection would not describe the current hand-written prologues accurately.

## Limitations

Windows is the only implemented platform. Linux and PolyOS are not modified. The native `EDIT` control is temporary and is not the future portable text engine. The prototype has finite path/document limits and does not yet include tabs, plugins, custom rendering, IME handling, or complex text shaping.

## Portability status

`src/text.asm` contains no WinAPI imports and is the planned basis for future platform-specific file/UI integration. Linux and PolyOS ports are deferred until the Windows behavior is validated.
