# MSF Notepad Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and verify a usable Windows x86-64 MSF Notepad executable in NASM Assembly with native editing and UTF-8 TXT open/save support.

**Architecture:** Keep Win32 startup, windowing, file I/O, and state in `src/main.asm`; keep the required UTF-8/UTF-16 conversion helpers in `src/text.asm` with no WinAPI imports. Use a native `EDIT` control for the first editor backend and a small owner-created path prompt so the runtime imports remain KERNEL32 and USER32.

**Tech Stack:** NASM win64 object format, LLVM `lld-link`, Windows SDK 10.0.26100.0 import libraries, PowerShell build/test automation, PE inspection with LLVM tools.

**Spec:** `docs/superpowers/specs/2026-09-19-msf-notepad-design.md`

## Global Constraints

- Product code is Assembly x86-64 assembled by NASM.
- The executable is PE32+ with the Windows GUI subsystem and a custom Assembly entry point.
- No CRT, libc, C++ runtime, .NET, Electron, Qt, GTK, or Assembly third-party runtime library.
- Explicit imports are limited to `KERNEL32.dll` and `USER32.dll`.
- Windows API calls stay in the Windows integration layer; text algorithms stay independent of WinAPI.
- Do not modify Linux, PolyOS, Windows, Program Files, the user profile, or system PATH.

## Review Focus

- Invalid UTF-8 must fail without replacing bytes or marking the document clean; test with malformed continuation and truncated multibyte sequences.
- Safe-save failure must leave the destination bytes unchanged; test the independent temporary/replacement sequencing and preserve dirty state in the UI path.
- Paths with spaces and empty files must round-trip; test a spaced temporary path and zero-byte input.
- Unicode text must round-trip through UTF-8 and UTF-16; test BMP and supplementary-plane characters supported by the native edit control.
- ABI-sensitive callbacks and stack alignment must survive real startup and resize; test launching, typing, resizing, and closing the GUI executable.

---

### Task 1: Toolchain, scaffold, and deterministic build

**Files:**
- Create: `build.ps1`
- Create: `tools/README.md`
- Create: `tests/build_test.ps1`
- Create: `tests/pe_test.ps1`

**Interfaces:**
- Produces `build/msf-notepad.exe`, `build/msf-notepad.pdb` if generated, and build logs.
- `build.ps1` accepts no required arguments and uses `tools/nasm/nasm.exe`, `tools/llvm/bin/lld-link.exe`, and the SDK `kernel32.lib`/`User32.lib` paths.

- [ ] Write `tests/build_test.ps1` so it invokes `build.ps1` and asserts the EXE is absent before the first implementation exists, then run it to observe the expected missing-source failure.
- [ ] Download official portable NASM and LLVM archives into `D:\projects\msf-notepad\tools\downloads`, extract only the required executables under `tools\nasm` and `tools\llvm`, and record versions and source URLs in `tools/README.md`.
- [ ] Implement `build.ps1` with explicit paths, `nasm -f win64`, `lld-link /subsystem:windows /entry:Start /nodefaultlib /machine:x64`, and imports from the installed SDK.
- [ ] Run `build.ps1` against a minimal test object to verify NASM, lld-link, and the SDK import libraries work together; remove the temporary object after verification.
- [ ] Commit the toolchain/build scaffold as `build: add NASM and lld-link build pipeline`.

### Task 2: Independent UTF-8/UTF-16 helpers

**Files:**
- Create: `src/text.asm`
- Create: `tests/text_tests.asm`
- Modify: `build.ps1`

**Interfaces:**
- `utf8_to_utf16`: RCX source bytes, RDX byte count, R8 destination pointer, R9 destination capacity in UTF-16 code units; returns RAX code units or `-1` for invalid input/capacity failure.
- `utf16_to_utf8`: RCX UTF-16 source, RDX code-unit count, R8 destination bytes, R9 destination capacity; returns RAX bytes or `-1` for invalid surrogate input/capacity failure.
- `text.asm` has no `extern` declarations and no WinAPI symbols.

- [ ] Write `tests/text_tests.asm` cases for ASCII, a two-byte character, a surrogate-pair character, malformed continuation, truncated sequence, invalid surrogate, and insufficient capacity; run the test and observe unresolved symbols.
- [ ] Implement only the two conversion routines and checked length arithmetic in `src/text.asm`.
- [ ] Link and run `tests/text_tests.asm` as a console test using `ExitProcess`; verify all assertions pass and `dumpbin`/`llvm-readobj` shows only the intentional KERNEL32 test import.
- [ ] Commit as `feat: add standalone UTF-8 conversion helpers`.

### Task 3: Native GUI editor shell and document state

**Files:**
- Create: `src/main.asm`
- Modify: `build.ps1`
- Create: `tests/gui_smoke_test.ps1`

**Interfaces:**
- `Start` is the PE entry point and observes Windows x64 ABI stack alignment and shadow space.
- The main window title starts as `MSF Notepad`; the child `EDIT` control fills the client area and resizes on `WM_SIZE`.
- Menu commands are `IDM_NEW=1001`, `IDM_OPEN=1002`, `IDM_SAVE=1003`, and `IDM_SAVE_AS=1004`.

- [ ] Write a smoke test that launches the not-yet-built EXE and expects a clear missing-file failure; run it before production GUI code.
- [ ] Implement class registration, `CreateWindowExW`, the menu, multiline Unicode `EDIT` child, message loop, `WM_COMMAND`, `WM_SIZE`, `WM_CLOSE`, and `WM_DESTROY`.
- [ ] Implement dirty tracking from `EN_CHANGE`, title updates with an asterisk, and confirmation before New/close discards unsaved changes.
- [ ] Build and launch the GUI, then use Windows UI automation to type text, select text, resize, create a new document, and close it; record the real result.
- [ ] Commit as `feat: add native MSF Notepad editor window`.

### Task 4: UTF-8 file workflow and safe save

**Files:**
- Modify: `src/main.asm`
- Modify: `tests/gui_smoke_test.ps1`
- Create: `tests/file_roundtrip_test.ps1`

**Interfaces:**
- Open reads a whole UTF-8 file with checked size/allocation and replaces the edit content only after successful conversion.
- Save writes a same-directory temporary, calls `FlushFileBuffers`, closes it, replaces the destination, and deletes the temporary on failure or after a successful replacement when appropriate.
- Save As obtains a path through the owner-created path prompt and updates the current path only after a successful replacement.

- [ ] Write `tests/file_roundtrip_test.ps1` with empty, Unicode, spaced-path, and invalid-UTF-8 fixtures; run it before file code and observe the expected unavailable-command failures.
- [ ] Implement path prompt window and UTF-16 path retrieval using only USER32/KERNEL32.
- [ ] Implement open, New, Save, Save As, UTF-8 conversion, bounded heap allocation, same-directory temporary naming, flush/close, replacement, cleanup, and error dialogs.
- [ ] Run the file harness plus UI automation to open, edit, save, close, and reopen files; verify bytes after each successful round trip and verify invalid UTF-8 is rejected.
- [ ] Commit as `feat: add UTF-8 open and safe-save workflow`.

### Task 5: Final verification, measurements, and README

**Files:**
- Create: `README.md`
- Modify: `build.ps1`
- Create: `tests/final_verify.ps1`

**Interfaces:**
- `tests/final_verify.ps1` runs the complete build, text tests, PE/import checks, file tests, and GUI smoke test and exits nonzero on any failure.

- [ ] Write `tests/final_verify.ps1` with explicit checks for PE32+, GUI subsystem, KERNEL32/USER32-only imports, no CRT imports, and a nonzero EXE size; run it once to observe missing final artifacts.
- [ ] Add README objective, tools, exact build command, execution command, runtime dependencies, limitations, portability state, and actual test commands.
- [ ] Run the complete verification suite, inspect EXE size/import table, measure working-set memory for a running process, and record only observed values.
- [ ] Review `git diff`, `git status`, and all commits; commit as `docs: document build and verification results`.
