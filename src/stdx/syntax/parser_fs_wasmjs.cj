/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

func resolveSourceFilePath(_: String): String {
    throw UnsupportedException("parseFile is not supported on wasm32-js.")
}

func listPackageSourceFiles(_: String): Array<String> {
    throw UnsupportedException("parsePackage is not supported on wasm32-js.")
}

func readSourceFileText(_: String): String {
    throw UnsupportedException("parseFile is not supported on wasm32-js.")
}
