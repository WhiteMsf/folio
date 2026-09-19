# MSF Notepad — Design Specification

## Goal

Deliver the first usable Windows x86-64 MSF Notepad executable: a native GUI application written in NASM Assembly that can create, edit, open, save, close, and reopen UTF-8 TXT files.

## Constraints

- Product code is Assembly x86-64 assembled by NASM.
- The executable is PE32+ with the Windows GUI subsystem and a custom Assembly entry point.
- No CRT, libc, C++ runtime, .NET, Electron, Qt, GTK, or Assembly third-party runtime library.
- Explicit imports are limited to `KERNEL32.dll` and `USER32.dll` unless a concrete requirement proves otherwise.
- Windows API calls stay in the Windows integration layer; text algorithms stay independent of WinAPI.
- Windows is the only target in this milestone. Linux and PolyOS are future targets and are not modified.
- All project files, build output, portable build tools, and test artifacts belong under `D:\projects\msf-notepad` or another explicitly named `D:` tools directory.

## Architecture

`main.asm` owns process startup, the main window, menu commands, the temporary native `EDIT` control, document state, dialogs, and Win32 file operations. `text.asm` contains only the UTF-8/UTF-16 conversion and buffer helpers required at the file boundary; it has no external symbols or WinAPI references. The native `EDIT` control is a temporary editing backend, not the future portable text engine.

The application keeps a UTF-16 edit buffer through the native control and a UTF-16 current-path buffer. Opening reads the whole file with `CreateFileW`/`ReadFile`, converts UTF-8 to UTF-16, and replaces the edit content. Saving converts the edit content to UTF-8, writes a temporary file in the destination directory, flushes/closes it, then replaces the destination. The original remains untouched if any write, close, or replacement step fails; the temporary is removed when possible. The document becomes clean only after replacement succeeds.

The UI uses a small owner-created path prompt with an `EDIT` child and buttons, avoiding `COMDLG32.dll`. Menu commands are New, Open, Save, and Save As. Closing and destructive commands use a confirmation prompt when the document is modified.

## Error handling and limits

- Empty files open as an empty document.
- Invalid UTF-8 is rejected with a user-visible error; it is not silently replaced.
- File size is bounded by checked allocation and the available process heap; arithmetic overflow and allocation failure are errors.
- Read, write, flush/close, temporary cleanup, and replacement failures show an error and preserve the dirty state.
- The current path and document buffers have explicit finite limits suitable for a first version; exceeding them fails safely.
- The prototype relies on Windows `EDIT` behavior for selection, keyboard input, Unicode editing, and rendering.

## Verification

Automated checks will cover the independent UTF-8/UTF-16 routines, build/link success, explicit PE imports, absence of CRT imports, and safe-save file behavior. Windows UI automation will exercise startup, typing, resize, New, Open, Save, Save As, close/reopen, paths with spaces, and dirty-state behavior. When a failure condition cannot be induced reliably without destructive system changes, it will be documented as untested rather than claimed tested.

## Toolchain

Use the installed Windows SDK 10.0.26100.0 import libraries and portable NASM plus LLVM `lld-link` binaries stored outside the product runtime. No global installation or system `PATH` modification is required. The README will record exact tool paths and the reproducible build command.

## Out of scope

Tabs, plugins, configuration, telemetry, custom font rendering, manual IME/complex selection, a complete portable editor engine, Linux support, PolyOS changes, and third-party runtime dependencies.
