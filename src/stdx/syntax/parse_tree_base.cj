/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.*

enum ParsedImportKind {
    | Single
    | Alias
    | All
    | Multi
}

class ParsedComment {
    ParsedComment(let kind: Int8, let info: ?ParsedToken, let isLeadLine: Bool) {}
}

class ParsedCommentGroup {
    let items = ArrayList<?ParsedComment>()

    prop cms: Array<?ParsedComment> {
        get() {
            items.toArray()
        }
    }

    prop first: ParsedToken {
        get() {
            items[0].getOrThrow().info.getOrThrow()
        }
    }

    prop last: ParsedToken {
        get() {
            items[items.size - 1].getOrThrow().info.getOrThrow()
        }
    }
}

class ParsedCommentGroups {
    let leading = ArrayList<?ParsedCommentGroup>()
    let inner = ArrayList<?ParsedCommentGroup>()
    let trailing = ArrayList<?ParsedCommentGroup>()

    prop leadingComments: Array<?ParsedCommentGroup> {
        get() {
            leading.toArray()
        }
    }

    prop innerComments: Array<?ParsedCommentGroup> {
        get() {
            inner.toArray()
        }
    }

    prop trailingComments: Array<?ParsedCommentGroup> {
        get() {
            trailing.toArray()
        }
    }
}

class ParsedNodeBase {
    var begin = ParsePosition()
    var end = ParsePosition()
    var astKind = ""
    var filePath = ""
    let groups = ParsedCommentGroups()

    prop comments: ?ParsedCommentGroups {
        get() {
            groups
        }
    }
}

open class ParsedNode {
    let node = ParsedNodeBase()
    var isBroken = false
    var localMode: Array<ParsedToken> = []

    mut prop begin: ParsePosition {
        get() {
            node.begin
        }
        set(value) {
            node.begin = value
        }
    }

    mut prop end: ParsePosition {
        get() {
            node.end
        }
        set(value) {
            node.end = value
        }
    }

    prop nodeBase: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public open func forEachChild(_: (ParsedNode) -> Unit): Unit {}
}

class ParsedMacroExpandParam <: ParsedFuncParam {
    var invocation: ?ParsedMacroInvocation = None

    prop baseParam: ?ParsedFuncParam {
        get() {
            this
        }
    }
}
