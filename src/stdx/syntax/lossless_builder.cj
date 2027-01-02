/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.ParseResult
import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.collection.*

/* Reads the children of a concrete node in order. */
class GreenCursor {
    var next = 0

    GreenCursor(private let items: ArrayList<GreenItem>) {}

    prop more: Bool {
        get() {
            next < items.size
        }
    }

    prop current: GreenItem {
        get() {
            items[next]
        }
    }

    prop rest: Int64 {
        get() {
            items.size - next
        }
    }

    func ahead(distance: Int64): ?GreenItem {
        items.get(next + distance)
    }

    func see(kind: K): Bool {
        more && items[next].isToken(kind)
    }

    prop seesNode: Bool {
        get() {
            more && items[next].isNode
        }
    }

    prop seesToken: Bool {
        get() {
            more && !items[next].isNode
        }
    }

    func take(): GreenItem {
        if (!more) {
            throw IllegalStateException("The syntax tree ends before its node is complete.")
        }
        next++
        items[next - 1]
    }

    func token(): ParsedToken {
        take().token ?? throw IllegalStateException("The syntax tree has a node where a token belongs.")
    }

    func accept(kind: K): ?ParsedToken {
        if (see(kind)) {
            return token()
        }
        None
    }

    func position(kind: K): ParsePosition {
        accept(kind)?.pos ?? ParsePosition()
    }
}

/* Builds the tree the emitter and the comment attacher work on from the events of cjsyntax. */
class LosslessBuilder {
    let tree: GreenTree
    let holes = HashMap<Int64, ParseResult>()
    let positions: SourcePositions
    let sink: DiagnosticSink
    let textInput: Bool
    let wildcards: ArrayList<ParsedWildcardExpr>
    var minus: ?ParsedToken = None

    init(result: ParseResult, positions: SourcePositions, sink: DiagnosticSink, textInput: Bool,
        wildcards!: ArrayList<ParsedWildcardExpr> = ArrayList<ParsedWildcardExpr>()) {
        this.positions = positions
        this.sink = sink
        this.textInput = textInput
        this.wildcards = wildcards
        tree = GreenTree(result, positions)
        for (hole in result.interpolations) {
            holes.add(hole.stream.span(0).begin - 2, hole)
        }
    }

    func nestedBuilder(result: ParseResult): LosslessBuilder {
        LosslessBuilder(result, positions, sink, textInput, wildcards: wildcards)
    }

    prop tokens: ArrayList<ParsedToken> {
        get() {
            tree.tokens
        }
    }

    prop top: GreenItem {
        get() {
            tree.root.items[0]
        }
    }

    func misplacedWildcards(): ArrayList<ParsedWildcardExpr> {
        let found = ArrayList<ParsedWildcardExpr>()
        for (wildcard in wildcards where !wildcard.isAllowed) {
            found.add(wildcard)
        }
        found
    }

    func span<T>(node: T, item: GreenItem): T where T <: ParsedNode {
        range(node, item.begin, item.end)
    }

    // The surface tree keeps @~local as tokens, without exposing an extra AST child.
    func attachLocalMode(node: ParsedNode, item: GreenItem): Unit {
        match (item.kind) {
            case Green.LocalMode where item.items[1].isToken(K.BITNOT) =>
                node.localMode = Array<ParsedToken>(item.items.size, {i => item.items[i].token.getOrThrow()})
            case _ => ()
        }
    }

    func range<T>(node: T, begin: ParsePosition, end: ParsePosition): T where T <: ParsedNode {
        node.begin = begin
        node.end = end
        node
    }
}
