# Folio

A lightweight text editor, vibecoded in x86-64 Assembly.

Folio is a small, native text editor originally built for Windows using NASM and the Win32 API. It started as an experiment in building a usable editor with minimal dependencies and a small executable.

The long-term plan is to port Folio to **PolyOS**, our operating system project.

## Current state

Folio v0.1.0 supports basic text editing, opening and saving UTF-8 files, Unicode filenames, and safe file replacement.

The Windows version uses the native Win32 `EDIT` control. The text conversion core is kept separate from the Windows-specific code to make future ports easier.

## Building

Requirements:

* Windows
* NASM
* LLVM `lld-link`
* Windows SDK
* PowerShell

```powershell
git clone https://github.com/WhiteMsf/folio.git
cd folio
.\build.ps1
.\build\folio.exe
```

## Tests

See the `tests/` directory. The GUI round-trip automation has a known limitation in environments without reliable interactive desktop input; manual file round-trip tests have passed.

## Status

Windows is the only implemented platform. PolyOS support is planned, not yet implemented or supported.

## License

Folio is licensed under the MIT License. See [LICENSE](LICENSE). The locally downloaded NASM 3.02 build tool remains under its separate BSD-2-Clause license; it is build-time tooling and is not relicensed by Folio. See [tools documentation](tools/README.md).

## Development

Folio is an experimental, AI-assisted project. Its initial implementation was developed with Codex, with human-directed design, review and testing.
