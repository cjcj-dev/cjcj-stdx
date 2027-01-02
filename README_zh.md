# cjcj-stdx

[English](README.md) · [API 参考手册](doc/summary_cjnative.md) · [cjcj.dev](https://cjcj.dev) · [cjcj-docs](https://github.com/cjcj-dev/cjcj-docs)

[cjcj-dev/cjcj-stdx](https://github.com/cjcj-dev/cjcj-stdx) 是 [cjcj](https://github.com/cjcj-dev/cjcj) 的仓颉扩展库。仓颉程序通过 `stdx` 包使用 HTTP、TLS、密码学、压缩、编解码、序列化、日志、并发和测试等功能。

## 在 Linux x86-64 上构建

加载 cjcj SDK 环境，安装 Clang、`llvm-ar` 等归档工具、Git 和 OpenSSL 3 开发头文件。在仓库根目录执行：

```sh
cjpm build
```

在 cjpm 编译仓颉包之前，[build.cj](build.cj) 会构建原生库，并将目标平台所需的源码复制到 `build/packages/`。编译完成后，脚本将 SDK 文件放入 `target/linux_x86_64_cjnative/`。

`stdx.syntax` 使用 `cjsyntax` 包进行语法解析。构建时默认使用 SDK 自带的版本；设置 `CJCJ_SYNTAXCORE_SRC` 后，则从该变量指向的包目录编译。

| 目录 | 适用场景 |
| --- | --- |
| `static/stdx` | 默认静态库。优先使用已链接的 OpenSSL 符号，必要时在运行时加载动态库。在 Linux 上使用该回退机制时，请在应用的 `compile-option` 中加入 `-ldl`。 |
| `static-static-link-extern/stdx` | 静态库，运行时不再查找 OpenSSL。链接时将配套的 `libssl.a` 和 `libcrypto.a` 放在引用它们的 stdx 静态库之后。 |
| `dynamic/stdx` | 动态库。运行时需确保加载器能找到 stdx 及所需的 OpenSSL 动态库。 |

通过 `OPENSSL_INCLUDE_DIR` 或 `OPENSSL_ROOT_DIR` 指定自定义的 OpenSSL 安装位置。使用本地 zlib 源码时，设置 `STDX_ZLIB_SOURCE_DIR`。否则构建脚本会使用 `third_party/zlib/`，目录不存在时通过 Git 获取指定版本的源码。

## 使用 stdx

在应用的 `cjpm.toml` 中配置目标平台对应的库目录。以下示例假定应用目录与 `cjcj-stdx` 目录位于同一父目录中：

```toml
[target.x86_64-unknown-linux-gnu.bin-dependencies]
  path-option = ["../cjcj-stdx/target/linux_x86_64_cjnative/static/stdx"]
```

按 `stdx` 包名导入所需的函数。例如，以下程序输出 `636a`：

```cangjie
package example

import stdx.encoding.hex.toHexString

main() {
    println(toHexString([0x63u8, 0x6au8]))
}
```

## 交叉编译

选用包含目标平台标准库和运行时的 SDK，执行 `cjpm build --target <triple>`。通过 `STDX_CC`、`STDX_CXX`、`STDX_AR` 和 `STDX_SYSROOT` 指定原生工具链和系统根目录。也可设置 `STDX_TARGET` 和 `STDX_TARGET_DIR`，覆盖构建脚本自动识别的目标三元组和输出目录。

| 平台 | 目标配置 |
| --- | --- |
| Linux、macOS、Windows | [cjpm.toml](cjpm.toml) 为 Linux 和 macOS 配置了 x86-64 与 AArch64 目标，为 Windows 配置了 x86-64 MinGW 目标。 |
| OpenHarmony（OHOS） | 使用 `aarch64-linux-ohos` 或 `x86_64-linux-ohos`，并设置 `DEVECO_CANGJIE_HOME` 和 `DEVECO_OH_NATIVE_HOME`。 |
| Android | `build.cj` 将 Android 三元组映射到 `linux_android_<arch>_cjnative`。`cjpm.toml` 未预设 Android 目标，需显式提供目标三元组、NDK 工具链和系统根目录。 |
| Wasm32 | `wasm32-wasi`、`wasm32-wasip2`、`wasm32-wasip3` 和 `wasm32-js` 只构建部分包的静态库。[WASI 0.2](tests/wasip2/README.md) 和 [WASI 0.3](tests/wasip3/README.md) 还提供 HTTP 客户端。 |

## 源码与测试

| 路径 | 内容 |
| --- | --- |
| [src/stdx/](src/stdx/) | 包源码、原生绑定和 `*_test.cj` 单元测试。请修改这里的源文件，`build/packages/` 中的副本由构建脚本生成。 |
| [src/wasi/](src/wasi/)、[src/wasip2/](src/wasip2/)、[src/wasip3/](src/wasip3/) | 共用的 HTTP 客户端及各 WASI 目标的绑定 |
| [build/](build/) | 目标平台配置和构建模块 |
| [api/](api/) | 公开 API 基线与新增声明，由 [check-public-api.mjs](scripts/check-public-api.mjs) 核对 |
| [tests/](tests/) | 构建、CHIR、原生类型宽度和 WASI HTTP 测试 |
| [doc/](doc/)、[figures/](figures/) | API 手册和架构图 |

运行 `cjpm test` 执行包测试，运行 `node scripts/check-public-api.mjs` 核对公开声明与 API 记录。`stdx.encoding.json` 使用局部内存管理（Local Mode），因此包配置在测试构建中也会禁用 mock。

cjpm 不会自动发现合约词法标记工具和切面插件。在 Linux x86-64 上完成构建后，可按[单独测试命令](README.md#source-and-tests)验证这些组件。

## 许可

[Apache License 2.0 及运行时库例外条款](LICENSE) · [文档：CC BY 4.0](doc/LICENSE)
