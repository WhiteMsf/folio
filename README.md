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
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\file_safety_test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\file_roundtrip_test.ps1
```

Automated status for the current v0.1.0 candidate: build, text conversion, startup, resize, clean-close, prompt cancellation, title/path regression, ABI audit, PE audit, and native I/O safety all pass. `file_roundtrip_test.ps1` remains red because the graphical harness reaches the native path prompt but cannot complete synthetic path acceptance in this environment. It is not counted as a product failure or as an automated pass.

The title/path regression is deterministic and exercises relative paths, both UTF-16 separators, a dirty title, an accented character, a supplementary-plane emoji, and the title-buffer capacity check. It tests the platform-independent title builder directly. The file-safety regression uses disposable fixtures and native file APIs to verify partial-write rejection, failed replacement preservation, temporary cleanup, invalid-destination cleanup, and successful replacement; it does not claim to be GUI SavePath integration.

## Manual validation record

In an interactive Windows session, the basic file flow was manually validated: created `hello.txt`, typed `hello world`, saved it, cleared the editor, reopened the file, and recovered the original text. This manual result is recorded separately from the automated round-trip harness, which remains red because its synthetic path-entry injection is not valid in the current session.

`MANUAL_UNICODE_ROUNDTRIP_PASS`: in an interactive Windows session, a file with an accented and emoji filename was saved, the process was closed, and the file was reopened with its Unicode content and displayed title preserved. This is manual evidence and is intentionally separate from the automated round-trip harness.

Additional validation status: Unicode conversion (accented text and supplementary-plane emoji) passes in the independent text tests; prompt cancellation passes automatically; the deterministic native I/O contract test passes. The user manually confirmed same-path overwrite, Save As cancellation, invalid destination handling, and replacement failure with original-file preservation. These are recorded as manual PASS and are not attributed to the graphical harness.

## v0.1 manual release checklist

Use disposable files under a temporary directory; do not use the user's `hello.txt` or the manually validated Unicode file.

1. Save As to a new disposable path, edit, save again to the same path, close, and reopen. Confirm the replacement is complete and the previous content is not mixed in.
2. Open Save As, enter a disposable path, cancel, and confirm the current document and title remain unchanged.
3. Save As to a destination with a nonexistent parent or otherwise invalid path. Confirm an error is shown, the original file remains byte-for-byte unchanged, and no temporary file remains in its directory.
4. Force a replacement failure by keeping the destination open without sharing from another process. Attempt Save, confirm the error, verify the original bytes remain, then release the lock and confirm a later save succeeds.

Manual result: `MANUAL_SAME_PATH_OVERWRITE_PASS`, `MANUAL_SAVE_AS_CANCEL_PASS`, `MANUAL_INVALID_DESTINATION_PASS`, and `MANUAL_REPLACEMENT_FAILURE_PRESERVES_ORIGINAL_PASS`. The automated graphical round-trip remains a harness limitation: it finds the native path prompt and path edit, but synthetic acceptance does not complete the dialog in this environment. The product code was not changed to accommodate that harness.

## PE configuration audit

The linker is invoked with `/dynamicbase:no` and `/highentropyva:no` because this hand-written image has no base relocation directory. The code and data references are RIP-relative (`default rel`), and `llvm-readobj --relocations` reports no relocation entries; therefore the image is not rebasing-capable and must not advertise ASLR. `NX_COMPAT` remains enabled.

The image also has no `.pdata` or exception directory. This is acceptable for the current no-CRT, no-SEH, no-C++-unwind strategy, but it is a documented limitation: Windows unwind-based stack walking and asynchronous exception recovery are not supported by this milestone. Adding unwind metadata solely to satisfy an inspection would not describe the current hand-written prologues accurately.

## Limitations

Windows is the only implemented platform. Linux and PolyOS are not modified. The native `EDIT` control is temporary and is not the future portable text engine. The prototype has finite path/document limits and does not yet include tabs, plugins, custom rendering, IME handling, or complex text shaping.

## Portability status

`src/text.asm` contains no WinAPI imports and is the planned basis for future platform-specific file/UI integration. Linux and PolyOS ports are deferred until the Windows behavior is validated.
