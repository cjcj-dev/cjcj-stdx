/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.ArrayList
import std.fs.*
import std.sort.*

func resolveSourceFilePath(filePath: String): String {
    let fileInfo = try {
        let path = canonicalize(filePath)
        FileInfo(path)
    } catch (_: Exception) {
        throw IllegalArgumentException("Failed to read file '${filePath}'.")
    }
    if (fileInfo.path.extensionName != "cj") {
        throw IllegalArgumentException("Invalid file extension: expected 'cj', got '${fileInfo.path.extensionName}'.")
    } else if (!fileInfo.canRead()) {
        throw IllegalArgumentException("The file '${fileInfo.path}' is not readable.")
    } else if (!fileInfo.isRegular()) {
        throw IllegalArgumentException("Invalid path: '${fileInfo.path}' is not a regular file.")
    }
    fileInfo.path.toString()
}

func listPackageSourceFiles(dirPath: String): Array<String> {
    let fileInfos = try {
        var fileInfos = Directory.readFrom(dirPath)
        let comparator = {l: FileInfo, r: FileInfo => l.name.compare(r.name)}
        sort(fileInfos, by: comparator)
        fileInfos
    } catch (_: Exception) {
        throw IllegalArgumentException("Failed to read directory '${dirPath}'.")
    }
    let paths = ArrayList<String>()
    for (fileInfo in fileInfos) {
        if (fileInfo.path.extensionName == "cj") {
            paths.add(fileInfo.path.toString())
        }
    }
    paths.toArray()
}

func readSourceFileText(filePath: String): String {
    try {
        String.fromUtf8(File.readFrom(filePath))
    } catch (_: Exception) {
        throw IllegalArgumentException("Failed to parse file.")
    }
}
