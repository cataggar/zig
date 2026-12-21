# Installing Zig, `wazig`, `wazigc`, and `wazigl` Releases

Releases in `cataggar/zig` can be installed using [`ghr`](https://github.com/cataggar/ghr).

---

## Official Zig Releases (Mirrored from `ziglang.org`)

Stable Zig releases are mirrored automatically and unchanged from <https://ziglang.org/download/>.

Install without specifying a key:

```sh
ghr install cataggar/zig@v0.17.1
```

Or verify the download against the official Zig [minisign](https://jedisct1.github.io/minisign/) public key:

```sh
MINISIGN_PUB=RWSGOq2NVecA2UPNdBUZykf1CCb147pkmdtYxgb3Ti+JO/wCYvhbAb/U
ghr install cataggar/zig@v0.16.0 $MINISIGN_PUB
ghr install cataggar/zig@v0.17.1 $MINISIGN_PUB
```

---

## WebAssembly (`wasm64-wasip3`) Releases (`wazig`)

Pre-built WebAssembly (`wasm64-wasip3`) compiler releases (`v*-wazig.*`) are built with `-Doptimize=ReleaseFast` and Zig's self-hosted backends (without LLVM).

Each release publishes an unsigned `wazig.tar.zst` archive (containing `wazig.wasm` and a Wasm-focused `lib/` directory at archive root) and a `wazig.tar.zst.ghr` manifest sidecar (no `.minisig` files).

### Installing with `ghr`

Install `wazig` using `ghr` v0.10.2+:

```sh
ghr install cataggar/zig@v0.17.1-wazig.2
```

Verify the installed CLI shim:

```sh
wazig version
wazig --help
```

### Running Directly with `wasmtime`

To run `wazig.wasm` manually with [Wasmtime](https://wasmtime.dev/) after extracting `wazig.tar.zst`, mount `<extracted-dir>/lib` at guest `/lib` (pass `--zig-lib-dir` or set `ZIG_LIB_DIR` when cross-compiling against native target headers):

```sh
zstd -dc wazig.tar.zst | tar -C /path/to/wazig -xf -
wasmtime run \
  -W component-model-memory64=y \
  -W component-model-async=y \
  -W component-model-async-stackful=y \
  -W component-model-more-async-builtins=y \
  -W component-model-error-context=y \
  -W max-wasm-stack=67108864 \
  -W async-stack-size=67108864 \
  -S p3=y \
  -S cli-exit-with-code=y \
  -S inherit-env=y \
  --dir=/path/to/wazig/lib::/lib \
  --dir=. \
  /path/to/wazig/wazig.wasm build-exe hello.zig -target wasm32-wasi -fno-llvm
```

---

## Native Linux Self-Hosted Releases (`wazigc`)

Pre-built native Linux (`x86_64-linux` and `aarch64-linux`) compiler releases (`v*-wazigc.*`) are built from the `wazig` branch without LLVM (`-Denable-llvm=false`) using Zig's self-hosted native backends (`-Duse-llvm=false`).

Each release publishes unsigned `wazigc-x86_64-linux-<version>.tar.zst` and `wazigc-aarch64-linux-<version>.tar.zst` archives (containing `wazigc`, full `lib/`, `LICENSE`, and `README.md`, with no `.minisig` files).

Install `wazigc` alongside `zig`, `wazig`, and `wazigl` with `ghr`:

```sh
ghr install cataggar/zig@v0.17.1-wazigc.1 "?id=cataggar/zig/wazigc"
wazigc version
wazigc --help
```

---

## Native Multi-Platform LLVM Releases (`wazigl`)

Pre-built native compiler releases (`v*-wazigl.*`) are built from the `wazig` branch with LLVM, Clang, and LLD statically linked in (`-Denable-llvm=true -Dstatic-llvm`) and full `lib/`. (Earlier WASI `wazigl.wasm` releases are retired in favor of native `wazigl`.)

Each release publishes unsigned archives for:

* `wazigl-x86_64-linux-<version>.tar.zst` (static musl)
* `wazigl-aarch64-linux-<version>.tar.zst` (static musl)
* `wazigl-aarch64-macos-<version>.tar.zst`
* `wazigl-x86_64-macos-<version>.tar.zst`
* `wazigl-x86_64-windows-<version>.zip`

Each archive contains `wazigl` (`wazigl.exe` on Windows), full `lib/`, `LICENSE`, and `README.md`, with no `.minisig` files.

Install `wazigl` alongside `zig`, `wazig`, and `wazigc` with `ghr`:

```sh
ghr install cataggar/zig@v0.17.1-wazigl.2 "?id=cataggar/zig/wazigl"
wazigl version
wazigl --help
```

---

## Development Releases

Custom native development builds (such as the `libzigc` musl-libc-in-Zig releases, [#17](https://github.com/cataggar/zig/issues/17)) are published manually via the `build-release` workflow using stable Zig 0.17.1 as the host compiler and signed with the repository owner's minisign public key:

```sh
MINISIGN_PUB=RWQhfv+qEYWFiUiUqTeTGnyN3KQlTSVNpqhCST5HbBKZRi6SfCJhnVF4
ghr install cataggar/zig@v0.17.0-libc.2 $MINISIGN_PUB
```
