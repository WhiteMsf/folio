# Build tools

- NASM 3.02 portable: `tools/nasm/nasm.exe`, downloaded from the official NASM release archive and kept local to this workspace (ignored by Git).
- LLVM `lld-link.exe`: existing installation at `C:\Program Files\LLVM\bin\lld-link.exe`.
- Windows SDK import libraries: `C:\Program Files (x86)\Windows Kits\10\Lib\10.0.26100.0\um\x64`.

The build script uses explicit paths and does not modify the system `PATH`. The tools are build-time dependencies only; the executable does not ship them.
