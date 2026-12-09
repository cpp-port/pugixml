# pugixml External Build (Windows)

Standalone CMake formula for building `pugixml` 1.15 as a shared library on Windows using the `external_build.txt` scheme, modeled after `port/external_build/openssl` and `port/external_build/ffmpeg`.

Legacy repository contents (pugixml 1.12 with `pugixml.def`) are preserved under `_collection/`.

Outputs are normalized to the package name: `pugixml.dll`, `pugixml.lib` (MSVC) / `libpugixml.dll.a` (MinGW) and `pugixml.pdb` (MSVC Debug).

## Presets

- `windows-debug` / `windows-release`: Recent Windows (MSVC, Ninja)
- `xp-debug` / `xp-release`: Windows XP / ReactOS (`__REACTOS__=ON`, 32-bit MinGW MSVCRT)

## Layout

- Downloads: `<project_root>/../operating_system/external_build/.downloads/pugixml`
- Verified source: `<project_root>/../operating_system/external_build/pugixml`
- Build tree: `<project_root>/../operating_system/external_build/.build/pugixml/<toolchain>/<architecture>/<configuration>`
- Staged outputs: `<project_root>/../operating_system/storage-windows/<architecture>/<configuration>/{include,library,binary}`

## Usage

```powershell
cmake --preset windows-debug
cmake --build --preset windows-debug
```

Or via `application_build_helper`:

```powershell
application_build_helper --build port/base/pugixml x64 Debug
```
