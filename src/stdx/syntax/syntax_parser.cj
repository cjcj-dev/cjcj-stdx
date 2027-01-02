/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.*

/* Raised after a problem was reported, to unwind to the closest recovery point. */
class ParseFailure <: Exception {
    init() {
        super("syntax error")
    }
}

enum ExprContext {
    | Plain
    | Condition
    | CommaList
}

/* Recursive descent parser over the token stream of one source text. */
class SyntaxParser {
    let tokens: ArrayList<ParsedToken>
    let sink: DiagnosticSink
    private var index = 0
    private var lookIndex = -1
    private var crossedNewline = false
    private var skipNewlines = true
    private let wildcards = ArrayList<ParsedWildcardExpr>()
    var last: ParsedToken

    init(tokens: ArrayList<ParsedToken>, sink: DiagnosticSink) {
        this.tokens = tokens
        this.sink = sink
        this.last = ParsedToken(TK_SENTINEL, "", ParsePosition(1, 1), ParsePosition(1, 1))
    }

    static func ofText(text: String, base: ParsePosition, sink: DiagnosticSink): SyntaxParser {
        SyntaxParser(SourceLexer(text, base, sink).tokenize(), sink)
    }

    private func seek(): Unit {
        if (lookIndex >= 0) {
            return
        }
        var i = index
        crossedNewline = false
        while (true) {
            let kind = tokens[i].kind
            if (kind == TK_NL && skipNewlines) {
                crossedNewline = true
            } else if (kind != TK_COMMENT) {
                break
            }
            i++
        }
        lookIndex = i
    }

    prop look: ParsedToken {
        get() {
            seek()
            tokens[lookIndex]
        }
    }

    prop kind: UInt16 {
        get() {
            look.kind
        }
    }

    prop newlineSkipped: Bool {
        get() {
            seek()
            crossedNewline
        }
    }

    mut prop skippingNewlines: Bool {
        get() {
            skipNewlines
        }
        set(value) {
            skipNewlines = value
            lookIndex = -1
        }
    }

    prop offset: Int64 {
        get() {
            index
        }
    }

    func advance(): ParsedToken {
        let token = look
        if (token.kind != TK_NL && token.kind != TK_END) {
            last = token
        }
        if (token.kind != TK_END) {
            index = lookIndex + 1
            lookIndex = -1
        }
        token
    }

    func save(): (Int64, ParsedToken, Int64, Bool, Int64) {
        (index, last, sink.mark(), skipNewlines, wildcards.size)
    }

    func restore(state: (Int64, ParsedToken, Int64, Bool, Int64)): Unit {
        index = state[0]
        last = state[1]
        sink.rollback(state[2])
        skipNewlines = state[3]
        while (wildcards.size > state[4]) {
            wildcards.remove(at: wildcards.size - 1)
        }
        lookIndex = -1
    }

    func parseWildcard(): ParsedExpr {
        let token = advance()
        let wildcard = span(ParsedWildcardExpr(), token.pos)
        wildcards.add(wildcard)
        wildcard
    }

    /* Accepts '_' as the expression itself or as an element of a tuple. */
    func allowWildcards(target: ?ParsedExpr): Unit {
        match (target) {
            case Some(wildcard: ParsedWildcardExpr) => wildcard.isAllowed = true
            case Some(tuple: ParsedTupleLit) =>
                for (child in tuple.children) {
                    allowWildcards(child)
                }
            case _ => ()
        }
    }

    /* Only what follows a wildcard tells whether it is allowed, so the others are reported once parsing is over. */
    func reportMisplacedWildcards(): Unit {
        for (wildcard in wildcards where !wildcard.isAllowed) {
            sink.error(wildcard.begin, wildcard.end, "unexpected '_' wildcard", "expected expression, found wildcard")
        }
    }

    /* The n-th significant token after the lookahead. */
    func ahead(count: Int64): ParsedToken {
        seek()
        var i = lookIndex
        var remaining = count
        while (remaining > 0 && tokens[i].kind != TK_END) {
            i++
            if (tokens[i].kind != TK_NL && tokens[i].kind != TK_COMMENT) {
                remaining--
            }
        }
        tokens[i]
    }

    func see(expected: UInt16): Bool {
        kind == expected
    }

    func accept(expected: UInt16): Bool {
        if (kind == expected) {
            advance()
            return true
        }
        false
    }

    func span<T>(node: T, begin: ParsePosition): T where T <: ParsedNode {
        node.begin = begin
        node.end = last.end
        node
    }

    /* Problems */
    static func describe(token: ParsedToken): String {
        let kind = token.kind
        if (kind == TK_END) {
            return "'<EOF>'"
        }
        if (kind == TK_NL) {
            return "'<NL>'"
        }
        if ((kind >= TK_INT8 && kind < TK_IDENTIFIER && kind != TK_DOLLAR && kind != TK_UPPERBOUND) || kind == TK_AS ||
            kind == TK_IS) {
            return "keyword '${token.value}'"
        }
        if (kind == TK_INTEGER_LITERAL || kind == TK_FLOAT_LITERAL) {
            return "literal '${token.value}'"
        }
        if (kind == TK_STRING_LITERAL || kind == TK_MULTILINE_STRING || kind == TK_MULTILINE_RAW_STRING) {
            return "'string_literal'"
        }
        if (kind == TK_PACKAGE_IDENTIFIER) {
            return "'`${lastSegment(token.value)}`'"
        }
        "'${token.value}'"
    }

    /* The part of a backquoted composite name after its last separator. */
    private static func lastSegment(name: String): String {
        let text = name.replace("`", "")
        var begin = 0
        for (i in 0..text.size where text[i] == b' ' || text[i] == b'.' || text[i] == b'-') {
            begin = i + 1
        }
        text[begin..]
    }

    func report(message: String, hint: String): ParseFailure {
        let token = look
        let (begin, end) = if (token.kind == TK_END) {
            (last.end, last.end)
        } else {
            (token.pos, token.end)
        }
        sink.error(begin, end, "${message}, found ${describe(token)}", hint)
        ParseFailure()
    }

    func expected(what: String): ParseFailure {
        report("expected ${what}", "expected ${what} here")
    }

    func expect(wanted: UInt16, text: String): ParsedToken {
        if (kind != wanted) {
            throw expected("'${text}'")
        }
        advance()
    }

    /* "expected <what> <context>, found ...", pointing back at the token the context mentions. */
    func expectedAfter(what: String, context: String, anchor: ParsedToken, explained!: Bool = true): ParseFailure {
        let token = look
        let text = if (explained) {
            context
        } else {
            ""
        }
        let (begin, end) = if (token.kind == TK_END) {
            (last.end, last.end)
        } else {
            (token.pos, token.end)
        }
        sink.error(begin, end, "expected ${what} ${context}, found ${describe(token)}",
            "expected ${what} here", related: RelatedRange(anchor.pos, anchor.end, text))
        ParseFailure()
    }

    /* Reports an unclosed bracket and carries on as if it had been closed. */
    func expectClosing(open: ParsedToken, wanted: UInt16, text: String): ParsedToken {
        if (kind == wanted) {
            return advance()
        }
        if (!see(TK_END) || !sink.hasGrammaticalError) {
            sink.error(last.end, last.end.shift(1), "unclosed delimiter: '${open.value}'", "expected '${text}' here",
                related: RelatedRange(open.pos, open.end, "to match this opening '${open.value}'"))
        }
        let state = (index, last)
        while (!see(TK_END) && !newlineSkipped && !see(TK_LCURL) && !see(TK_RCURL) && !see(TK_SEMI)) {
            if (kind == wanted) {
                return advance()
            }
            advance()
        }
        index = state[0]
        last = state[1]
        lookIndex = -1
        ParsedToken(wanted, text, last.end, last.end)
    }

    /* Identifiers */
    static func isNameKind(kind: UInt16): Bool {
        kind == TK_IDENTIFIER || isContextualKeywordKind(kind)
    }

    func seeName(): Bool {
        isNameKind(kind)
    }

    func expectName(context: String): ParsedToken {
        if (!seeName()) {
            throw report("expected identifier ${context}", "expected identifier here")
        }
        advance()
    }

    /* Operators spelled with several adjacent tokens */
    private func adjacent(offset: Int64, wanted: UInt16): Bool {
        seek()
        let i = lookIndex + offset
        i < tokens.size && tokens[i].kind == wanted && tokens[i - 1].end == tokens[i].pos
    }

    func currentOperator(): (UInt16, Int64) {
        let current = kind
        if (current == TK_GT) {
            if (adjacent(1, TK_GT)) {
                return if (adjacent(2, TK_ASSIGN)) {
                    (TK_RSHIFT_ASSIGN, 3)
                } else {
                    (TK_RSHIFT, 2)
                }
            }
            if (adjacent(1, TK_ASSIGN)) {
                return (TK_GE, 2)
            }
        }
        if (current == TK_QUEST && adjacent(1, TK_QUEST)) {
            return (TK_COALESCING, 2)
        }
        (current, 1)
    }

    func seeDoubleArrow(): Bool {
        see(TK_DOUBLE_ARROW) || (see(TK_ASSIGN) && adjacent(1, TK_GT))
    }

    func acceptDoubleArrow(): ?ParsePosition {
        if (see(TK_DOUBLE_ARROW)) {
            return advance().pos
        }
        if (seeDoubleArrow()) {
            let position = advance().pos
            advance()
            return position
        }
        None
    }

    func acceptBackArrow(): ?ParsePosition {
        if (see(TK_BACKARROW)) {
            return advance().pos
        }
        if (see(TK_LT) && adjacent(1, TK_SUB)) {
            let position = advance().pos
            advance()
            return position
        }
        None
    }

    func skipTerminators(): Bool {
        var found = newlineSkipped
        while (see(TK_SEMI) || see(TK_NL)) {
            advance()
            found = true
        }
        found || newlineSkipped
    }

    /* Moves past the rest of a broken construct, never beyond the closing brace of the enclosing block. */
    func recover(start: Int64): Unit {
        skippingNewlines = true
        var depth = 0
        if (index == start && !see(TK_END) && !see(TK_RCURL)) {
            if (see(TK_LCURL)) {
                depth++
            }
            advance()
        }
        while (!see(TK_END)) {
            if (see(TK_LCURL)) {
                depth++
            } else if (see(TK_RCURL)) {
                if (depth == 0) {
                    return
                }
                depth--
            } else if (depth == 0 && (newlineSkipped || see(TK_SEMI))) {
                return
            }
            advance()
        }
    }
}
