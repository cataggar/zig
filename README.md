![ZIG](https://ziglang.org/img/zig-logo-dynamic.svg)

A general-purpose programming language and toolchain for maintaining
**robust**, **optimal**, and **reusable** software.

https://ziglang.org/

## `cataggar/zig` Fork & Mirror

A personal mirror and build of the [Zig](https://ziglang.org) compiler.

### Branches

- **`wazig`** (default) — WebAssembly (`wasm64-wasip3`) Zig compiler (`wazig`),
  native Linux self-hosted Zig compiler (`wazigc`), and native multi-platform
  LLVM-enabled Zig compiler (`wazigl`) source tree, plus the release and CI
  workflows that mirror official Zig releases and build development binaries.
- **`master`** — a mirror of the upstream Zig source from
  [codeberg.org/ziglang/zig](https://codeberg.org/ziglang/zig) (the Zig project
  migrated from GitHub to Codeberg). Synced daily at 5:15 AM Central Time
  (`America/Chicago`), automatically adjusting for daylight saving time.

### Releases

Releases are installed with [`ghr`](https://github.com/cataggar/ghr). See
[`doc/installation.md`](doc/installation.md) for minisign signature verification
and running `wazig.wasm` directly with `wasmtime`.

#### Official Zig Releases (mirrored from ziglang.org)

Stable Zig releases are mirrored automatically from
<https://ziglang.org/download/>:

```sh
ghr install cataggar/zig@v0.17.1
```

#### WebAssembly (`wasm64-wasip3`) Releases (`wazig`)

Pre-built WebAssembly (`wasm64-wasip3`) compiler releases built with
`-Doptimize=ReleaseFast` and self-hosted backends (without LLVM):

```sh
ghr install cataggar/zig@v0.17.1-wazig.2
wazig version
wazig --help
```

#### Native Linux Self-Hosted Releases (`wazigc`)

Pre-built native Linux (`x86_64-linux` and `aarch64-linux`) Zig compiler
releases built without LLVM using Zig's self-hosted native backends:

```sh
ghr install cataggar/zig@v0.17.1-wazigc.1 "?id=cataggar/zig/wazigc"
wazigc version
```

#### Native Multi-Platform LLVM Releases (`wazigl`)

Pre-built native (`x86_64-linux`, `aarch64-linux`, `aarch64-macos`,
`x86_64-macos`, and `x86_64-windows`) Zig compiler releases built from the
`wazig` branch with LLVM, Clang, and LLD statically linked in and full `lib/`:

```sh
ghr install cataggar/zig@v0.17.1-wazigl.2 "?id=cataggar/zig/wazigl"
wazigl version
```

## Documentation

* [`doc/installation.md`](doc/installation.md) — Installing `wazig`, `wazigc`, `wazigl`, and native Zig releases with `ghr`, minisign verification keys, and running `wazig.wasm` directly with `wasmtime`.
* [`doc/wazig-changes.md`](doc/wazig-changes.md) — Summary of all compiler, linker, standard library, and `lib/c` changes in `wazig` (based on Zig 0.17.1).
* [`doc/building.md`](doc/building.md) — Building `wazig`, `wazigc`, `wazigl`, Zig, and LLVM/Clang/LLD from source across POSIX and Windows.
* [`doc/debugging-and-testing.md`](doc/debugging-and-testing.md) — Editing source code, running the test suite (native, QEMU, Wine, Wasmtime), Autodoc, `translate-c`, and debugging with LLDB.
* [`doc/build.zig.zon.md`](doc/build.zig.zon.md) — `build.zig.zon` package manifest specification.

For official Zig documentation, refer to the **Release Notes**, **Language
Reference**, or **Standard Library Documentation** on the
[Zig download page](https://ziglang.org/download), or run `zig std` from a
release installation.
