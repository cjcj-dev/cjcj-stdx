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

func layoutTokens(tokens: Tokens): String {
    let text = StringBuilder()
    var depth = 0
    for (i in 0..tokens.size) {
        let token = tokens[i]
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

func macroTokenLexer(text: String, begin: ParsePosition, sink: DiagnosticSink): SourceLexer {
    let lexer = SourceLexer(text, begin, sink)
    lexer.reservesExclave = false
    lexer
}

/* Converts macro tokens to parser tokens, either keeping their positions or laying them out afresh. */
func lexTokens(tokens: Tokens, refreshPos: Bool, sink: DiagnosticSink): ArrayList<ParsedToken> {
    if (refreshPos) {
        return macroTokenLexer(layoutTokens(tokens), ParsePosition(1, 1), sink).tokenize()
    }
    let result = ArrayList<ParsedToken>()
    var end = ParsePosition(1, 1)
    for (i in 0..tokens.size) {
        let token = tokens[i]
        let begin = ParsePosition(token.pos.line, token.pos.column)
        match (token.kind) {
            case ILLEGAL => result.add(ParsedToken(TK_ILLEGAL, token.value, begin, begin.shift(token.value.size)))
            case PACKAGE_IDENTIFIER =>
                result.add(ParsedToken(TK_PACKAGE_IDENTIFIER, token.value, begin, begin.shift(token.value.size)))
            case END => ()
            case _ =>
                for (item in macroTokenLexer(renderToken(token), begin, sink).tokenize() where item.kind != TK_END) {
                    result.add(item)
                }
        }
        if (result.size > 0) {
            end = result[result.size - 1].end
        }
    }
    result.add(ParsedToken(TK_END, "", end, end))
    result
}
