# Folio

Folio is a small native Windows x86-64 text editor written in NASM Assembly. It currently uses the native Unicode `EDIT` control as its temporary editing backend and reads/writes UTF-8 TXT files.

## Requirements

- Windows x86-64.
- NASM 3.02 portable at `tools\nasm\nasm.exe`.
- LLVM `lld-link.exe`.
- Windows SDK x64 import libraries.

The runtime has no CRT, libc, .NET, GUI framework, or third-party Assembly dependency. Explicit imports are limited to `KERNEL32.dll` and `USER32.dll`. Build tools are not runtime dependencies.

## Clone, build, and run

The repository is intended to be cloned as `folio`:

```powershell
git clone https://github.com/OWNER/folio.git
cd folio
```

In this workspace, build from `D:\projects\msf-notepad` with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build.ps1
.\build\folio.exe
```

The build uses explicit tool paths and does not modify the system `PATH`.

## Tests

Run an individual test with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\pe_test.ps1
```

The test scripts cover build, GUI startup and layout, text conversion, title/path handling, ABI and PE checks, prompt cancellation, and native I/O safety. `file_roundtrip_test.ps1` remains a known red test because its synthetic graphical path-entry automation cannot complete the native prompt in the current environment; this is not treated as an automated product pass.

## Structure

- `src/main.asm` — Windows GUI, document state, and file workflow.
- `src/text.asm` — WinAPI-independent UTF-8/UTF-16 conversion.
- `src/title.asm` — WinAPI-independent title/path formatting.
- `tests/` — Assembly and PowerShell tests.
- `tools/` — build-tool documentation and local tools.
- `build/` — generated objects and executables; ignored by Git.

## Known limitations

Windows is the only implemented platform. Linux and PolyOS are not modified. The native `EDIT` control is temporary and is not the future portable text engine. The editor has finite document/path limits and does not provide tabs, plugins, custom rendering, IME handling, or complex text shaping. The PE has no relocation or unwind directory and is built without ASLR metadata. The graphical round-trip harness remains limited as described above.

The v0.1.0 manual validations remain recorded: basic round-trip, Unicode filename/content/title round-trip, same-path overwrite, Save As cancellation, invalid destination handling, and replacement failure with original preservation. These results are manual evidence and are not attributed to the graphical harness.

The existing `v0.1.0` tag and historical commits retain the project identity used at that time. This rename is a later commit; no new functionality is introduced.
