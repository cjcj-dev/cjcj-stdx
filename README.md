# cjcj-stdx

[简体中文](README_zh.md) · [API reference](doc/summary_cjnative_EN.md) · [cjcj.dev](https://cjcj.dev) · [cjcj-docs](https://github.com/cjcj-dev/cjcj-docs)

[cjcj-dev/cjcj-stdx](https://github.com/cjcj-dev/cjcj-stdx) provides the `stdx` extension libraries for [cjcj](https://github.com/cjcj-dev/cjcj). Cangjie programs import these packages for HTTP and TLS, cryptography, compression, encoding, serialization, logging, concurrency and testing.

## Build on Linux x86-64

Activate the cjcj SDK and install Clang, an archiver such as `llvm-ar`, Git and the OpenSSL 3 development headers. From the repository root, run:

```sh
cjpm build
```

Before cjpm compiles the Cangjie packages, [build.cj](build.cj) builds the native libraries and copies the selected sources into `build/packages/`. After compilation it places the SDK files in `target/linux_x86_64_cjnative/`.

`stdx.syntax` parses with the `cjsyntax` package. The build takes it from the SDK, or compiles it from the package directory that `CJCJ_SYNTAXCORE_SRC` points to.

| Directory | When to use it |
| --- | --- |
| `static/stdx` | Default static libraries. OpenSSL bindings prefer linked symbols and can load shared libraries at runtime. On Linux, add `-ldl` to the application's `compile-option` for this fallback. |
| `static-static-link-extern/stdx` | Static libraries without runtime OpenSSL lookup. Link matching `libssl.a` and `libcrypto.a` after the stdx archives that use them. |
| `dynamic/stdx` | Shared libraries. Make the stdx libraries and any required OpenSSL libraries available to the runtime loader. |

Set `OPENSSL_INCLUDE_DIR` or `OPENSSL_ROOT_DIR` for a custom OpenSSL installation. To use local zlib sources, set `STDX_ZLIB_SOURCE_DIR`. Otherwise the build uses `third_party/zlib/`, fetching the pinned revision with Git if the directory is absent.

## Use stdx

Add the library directory for your target to the application's `cjpm.toml`. This example assumes the application and `cjcj-stdx` are sibling directories:

```toml
[target.x86_64-unknown-linux-gnu.bin-dependencies]
  path-option = ["../cjcj-stdx/target/linux_x86_64_cjnative/static/stdx"]
```

Import the package by its `stdx` name. For example, this program prints `636a`:

```cangjie
package example

import stdx.encoding.hex.toHexString

main() {
    println(toHexString([0x63u8, 0x6au8]))
}
```

## Cross-compilation

Use `cjpm build --target <triple>` with an SDK containing the target standard library and runtime. Set `STDX_CC`, `STDX_CXX`, `STDX_AR` and `STDX_SYSROOT` to select the native tools and sysroot. The build hooks also accept `STDX_TARGET` and `STDX_TARGET_DIR` to override target and output directory detection.

| Platform | Target selection |
| --- | --- |
| Linux, macOS, Windows | [cjpm.toml](cjpm.toml) defines x86-64 and AArch64 targets for Linux and macOS, and x86-64 MinGW for Windows. |
| OpenHarmony (OHOS) | Use `aarch64-linux-ohos` or `x86_64-linux-ohos` with `DEVECO_CANGJIE_HOME` and `DEVECO_OH_NATIVE_HOME` set. |
| Android | `build.cj` maps Android triples to `linux_android_<arch>_cjnative`. Supply the target triple, NDK toolchain and sysroot explicitly; `cjpm.toml` has no Android preset. |
| Wasm32 | `wasm32-wasi`, `wasm32-wasip2`, `wasm32-wasip3` and `wasm32-js` build a subset of packages as static libraries. The WASI HTTP client is available on [WASI 0.2](tests/wasip2/README.md) and [WASI 0.3](tests/wasip3/README.md). |

## Source and tests

| Path | Contents |
| --- | --- |
| [src/stdx/](src/stdx/) | Package sources, native bindings and `*_test.cj` unit tests. Edit these files, not the generated copies in `build/packages/`. |
| [src/wasi/](src/wasi/), [src/wasip2/](src/wasip2/), [src/wasip3/](src/wasip3/) | Shared HTTP client and target-specific WASI bindings |
| [build/](build/) | Target configuration and build modules |
| [api/](api/) | Public API baseline and additions checked by [check-public-api.mjs](scripts/check-public-api.mjs) |
| [tests/](tests/) | Build, CHIR, native type width and WASI HTTP checks |
| [doc/](doc/), [figures/](figures/) | API manuals and diagrams |

Run `cjpm test` for package tests and `node scripts/check-public-api.mjs` to compare public declarations with the API registry. `stdx.encoding.json` uses local mode, so its package configuration disables mocking even in test builds.

The token helpers and aspect plugins sit outside cjpm's package discovery tree. To test them after a Linux x86-64 build:

```bash
cjc --test --no-sub-pkg -p src/stdx/contract/macros/tokens -o target/tokens_test
target/tokens_test
lib="$PWD/target/linux_x86_64_cjnative/dynamic/stdx"
for plugin in collect_aspects weave_aspects; do
    cjc --test --no-sub-pkg -p "src/stdx/aspect_cj/plugins/$plugin" --import-path "$lib" \
        -L "$lib" -lstdx.aspect_cj -lstdx.chir -lstdx.plugin.manager -o "target/${plugin}_test"
    LD_LIBRARY_PATH="$lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" "target/${plugin}_test"
done
```

## License

[Apache License 2.0 with Runtime Library Exception](LICENSE) · [Documentation: CC BY 4.0](doc/LICENSE)
