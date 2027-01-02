/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.collection.*

extend LosslessBuilder {
    static func isMacroCall(item: GreenItem): Bool {
        match (item.kind) {
            case Green.MacroCall => true
            case _ => false
        }
    }

    func invocation(outer: GreenItem): ParsedMacroInvocation {
        let item = if (outer.items[0].isNode) { outer.items[0] } else { outer }
        let result = ParsedMacroInvocation()
        let cursor = GreenCursor(item.items)
        let at = cursor.token()
        result.atPos = at.pos
        result.isCompileTimeVisible = at.isKind(K.AT_EXCL)
        let (names, poses, _) = path(nameOnly(cursor))
        let full = StringBuilder()
        for (i in 0..names.size) {
            full.append(if (i == 0) { "" } else { "." })
            full.append(names[i] ?? "")
        }
        result.fullName = full.toString()
        result.identifier = names[names.size - 1] ?? ""
        result.identifierPos = poses[0]
        while (cursor.more) {
            let open = cursor.take()
            let opening = open.first.getOrThrow()
            let close = if (open.isNode) { open.last.getOrThrow() } else {
                closing(cursor, if (opening.isKind(K.LSQUARE)) { K.RSQUARE } else { K.RPAREN })
            }
            let tokens = macroTokens(tree.tokensBetween(opening.row, close.row))
            if (opening.isKind(K.LSQUARE)) {
                result.leftSquarePos = opening.pos
                result.rightSquarePos = close.pos
                result.attrs = tokens
            } else {
                result.hasParenthesis = true
                result.leftParenPos = opening.pos
                result.rightParenPos = close.pos
                result.args = tokens
            }
        }
        result
    }

    func closing(cursor: GreenCursor, kind: K): ParsedToken {
        while (cursor.more) {
            let item = cursor.take()
            if (item.isToken(kind)) {
                return item.token.getOrThrow()
            }
        }
        throw IllegalStateException("A macro call must close its brackets.")
    }

    /* A backslash only keeps a bracket from counting, so it is not passed on. */
    func macroTokens(raw: ArrayList<ParsedToken>): Array<?ParsedToken> {
        let result = ArrayList<?ParsedToken>()
        for (i in 0..raw.size) {
            let token = raw[i]
            if (token.isKind(K.ILLEGAL) && token.value == "\\" && i + 1 < raw.size) {
                let next = raw[i + 1]
                if (next.isKind(K.LPAREN) || next.isKind(K.RPAREN) || next.isKind(K.LSQUARE) || next.isKind(K.RSQUARE)) {
                    continue
                }
            }
            result.add(token)
        }
        result.toArray()
    }

    func declarationTokens(item: GreenItem): Array<?ParsedToken> {
        macroTokens(tree.tokensBetween(item.first.getOrThrow().row - 1, item.last.getOrThrow().row + 1))
    }

    func macroDecl(item: GreenItem, target: ?GreenItem): ParsedDecl {
        let result = ParsedMacroExpandDecl()
        let call = invocation(item)
        var end = item.end
        if (let Some(rest) <- target) {
            call.decl = declaration(rest)
            call.args = declarationTokens(rest)
            end = rest.end
        }
        result.invocation = call
        result.declBase.identifier = call.identifier
        result.declBase.identifierPos = call.identifierPos
        result.node.astKind = "macro_expand_decl"
        range(result, item.begin, end)
    }

}
