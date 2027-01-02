/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.ast.{Token, Tokens, TokenKind}
import std.collection.*

/* Whether two neighbouring tokens are separated by a space when a token sequence is laid out as text. */
func checkAddSpace(current: TokenKind, next: TokenKind): Bool {
    match (current) {
        case DOT | QUEST | DOLLAR | LPAREN | LSQUARE | AT | AT_EXCL | ILLEGAL | NL => return false
        case _ => ()
    }
    match (next) {
        case DOT | COLON | COMMA | SEMI | QUEST | LPAREN | RPAREN | LSQUARE | RSQUARE | NL | END => return false
        case _ => ()
    }
    match ((current, next)) {
        case (GT, GT) | (GT, ASSIGN) | (IDENTIFIER, NOT) | (BITNOT, INIT) => false
        case _ => true
    }
}

/* Whether the token at the index is separated from its successor; nothing follows the last one. */
func isFollowedBySpace(tokens: Tokens, index: Int64): Bool {
    index + 1 < tokens.size && checkAddSpace(tokens[index].kind, tokens[index + 1].kind)
}

func renderToken(token: Token): String {
    let text = token.value
    match (token.kind) {
        case STRING_LITERAL => "\"${text}\""
        case SINGLE_QUOTED_STRING_LITERAL => "'${text}'"
        case JSTRING_LITERAL => "J\"${text}\""
        case RUNE_LITERAL => "r'${text}'"
        case RUNE_BYTE_LITERAL => if (text.startsWith("b'")) {
            text
        } else {
            "b'${text}'"
        }
        case MULTILINE_STRING => "\"\"\"\n${text}\"\"\""
        case MULTILINE_RAW_STRING =>
            let fence = "#" * Int64(token.delimiterNum)
            "${fence}\"${text}\"${fence}"
        case DOLLAR_IDENTIFIER => if (text.startsWith("$")) {
            text
        } else {
            "$" + text
        }
        case NL => "\n"
        case _ => text
    }
}

func layoutTokens(tokens: Tokens, offsets!: ArrayList<Int64> = ArrayList<Int64>()): String {
    let text = StringBuilder()
    var depth = 0
    for (i in 0..tokens.size) {
        let token = tokens[i]
        offsets.add(text.size)
        text.append(renderToken(token))
        if (token.kind == TokenKind.LCURL) {
            depth++
        } else if (token.kind == TokenKind.RCURL && depth > 0) {
            depth--
        } else if (token.kind == TokenKind.NL && i + 1 < tokens.size && tokens[i + 1].kind != TokenKind.NL) {
            let closes = tokens[i + 1].kind == TokenKind.RCURL && depth > 0
            text.append("    " * (depth - (if (closes) { 1 } else { 0 })))
        }
        if (isFollowedBySpace(tokens, i)) {
            text.append(" ")
        }
    }
    text.toString()
}

