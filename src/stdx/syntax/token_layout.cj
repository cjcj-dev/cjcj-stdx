/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{Span, Token as CoreToken, TokenKind as K, TokenLayout, TokenSpec}
import std.ast.{getTokenKind, Token, Tokens, TokenKind}
import std.collection.HashMap

// std.ast exposes the compiler token numbers in only one direction.
private func tokenKinds(): HashMap<String, K> {
    let kinds = HashMap<String, K>()
    for (code in 0..K.WHITESPACE.code) {
        let kind = TokenSpec.fromCode(code)
        // Some std.ast versions tag local-mode words as keywords. The core recognizes
        // these contextual modifiers on identifier rows, including in macro input.
        let mapped = if (kind == K.EXCLAVE || kind == K.DEMODE) {
            TokenSpec.keyword(TokenSpec.spelling(kind))
        } else {
            kind
        }
        kinds.add(getTokenKind(UInt16(code)).toString(), mapped)
    }
    kinds.add(TokenKind.SINGLE_QUOTED_STRING_LITERAL.toString(), K.STRING_LITERAL)
    kinds
}

private let coreKinds = tokenKinds()

func coreToken(token: Token, ordinal: Int64): CoreToken {
    let raw = renderToken(token)
    let pos = token.pos
    // Keep adjacency independent of refreshed layout. Columns are byte offsets within a line.
    let begin = (Int64(pos.line) << 32) + Int64(pos.column)
    let origin = Span(UInt64(pos.fileID), begin, begin + raw.size)
    CoreToken(coreKinds[token.kind.toString()], raw, value: token.value, origin: origin, ordinal: ordinal,
        quoteForm: if (token.isSingleQuote) { b'\'' } else { b'"' }, delimiter: UInt32(token.delimiterNum))
}

/* Whether the token at the index is separated from its successor; nothing follows the last one. */
func isFollowedBySpace(tokens: Tokens, index: Int64): Bool {
    index + 1 < tokens.size &&
        TokenLayout.spaceBetween(coreToken(tokens[index], index), coreToken(tokens[index + 1], index + 1))
}

func renderToken(token: Token): String {
    let text = token.value
    match (token.kind) {
        case STRING_LITERAL | SINGLE_QUOTED_STRING_LITERAL => if (token.isSingleQuote) { "'${text}'" } else { "\"${text}\"" }
        case JSTRING_LITERAL => "J\"${text}\""
        case RUNE_LITERAL => if (token.isSingleQuote) { "r'${text}'" } else { "r\"${text}\"" }
        case RUNE_BYTE_LITERAL => if (text.startsWith("b'")) {
            text
        } else {
            "b'${text}'"
        }
        case MULTILINE_STRING =>
            let mark = if (token.isSingleQuote) { "'''" } else { "\"\"\"" }
            "${mark}\n${text}${mark}"
        case MULTILINE_RAW_STRING =>
            let fence = "#" * Int64(token.delimiterNum)
            let mark = if (token.isSingleQuote) { "'" } else { "\"" }
            "${fence}${mark}${text}${mark}${fence}"
        case DOLLAR_IDENTIFIER => if (text.startsWith("$")) {
            text
        } else {
            "$" + text
        }
        case NL => "\n"
        case END => ""
        case _ => text
    }
}
