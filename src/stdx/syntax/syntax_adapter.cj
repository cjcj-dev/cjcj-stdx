/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{lex, LineMap, ParseResult, Source, TokenSpec, TokenStream}
import cjsyntax.SyntaxKind as Green
import cjsyntax.EventKind as CoreEvent
import cjsyntax.TokenKind as CoreTokenKind
import std.collection.*

let TK_NL = UInt16(CoreTokenKind.NL.code)
let TK_COMMENT = UInt16(CoreTokenKind.COMMENT.code)
let TK_SEMI = UInt16(CoreTokenKind.SEMI.code)
let TK_END = UInt16(CoreTokenKind.END.code)

struct ParsePosition {
    let fileId: UInt32
    let line: Int32
    let column: Int32

    init() {
        this(0, 0)
    }

    init(line: Int32, column: Int32) {
        this.fileId = 0
        this.line = line
        this.column = column
    }

    prop isZero: Bool {
        get() {
            line == 0 && column == 0
        }
    }

    func shift(columns: Int64): ParsePosition {
        ParsePosition(line, column + Int32(columns))
    }

    operator func ==(other: ParsePosition): Bool {
        line == other.line && column == other.column
    }

    operator func !=(other: ParsePosition): Bool {
        !(this == other)
    }

    operator func <(other: ParsePosition): Bool {
        line < other.line || (line == other.line && column < other.column)
    }

    operator func >(other: ParsePosition): Bool {
        other < this
    }

    operator func <=(other: ParsePosition): Bool {
        !(other < this)
    }
}

/* A literal part of an interpolated string, or the tokens between '${' and '}'. */
class StringPiece {
    StringPiece(let hole: ?Int64, let value: String, let begin: ParsePosition, let end: ParsePosition) {}
}

class ParsedToken {
    var delimiterNum: UInt32 = 0
    var isSingleQuote = false
    var pieces = ArrayList<StringPiece>()
    var row = -1

    ParsedToken(var kind: UInt16, var value: String, var pos: ParsePosition, var end: ParsePosition) {}

    prop hasEscape: Bool {
        get() {
            kind != TK_COMMENT && pos.line == end.line && pos.shift(value.size + 1) == end
        }
    }

    func isKind(expected: CoreTokenKind): Bool {
        Int64(kind) == expected.code
    }
}

// This local-mode keyword is intentionally lexed as an identifier in macro input.
func isReservedName(text: String): Bool {
    text == TokenSpec.spelling(CoreTokenKind.EXCLAVE)
}

func isValidIdentifier(text: String, useContextualKeywords: Bool): Bool {
    let stream = lex(Source(text))
    if (!stream.diagnostics.isEmpty() || stream.size == 0 || stream.raw(0) != text || text == "_" || isReservedName(text)) {
        return false
    }
    let kind = stream.kind(0)
    kind == CoreTokenKind.IDENTIFIER || (useContextualKeywords && TokenSpec.contextual(kind))
}

/* Maps offsets in the text cjsyntax parsed to the positions stdx.syntax publishes. */
class SourcePositions {
    private let stream: TokenStream
    private let lines: ?LineMap
    private let begins: Array<ParsePosition>

    init(stream: TokenStream, begins!: ?Array<ParsePosition> = None) {
        this.stream = stream
        this.lines = if (begins.isNone()) { LineMap(stream.source) } else { None }
        this.begins = begins ?? []
    }

    func at(offset: Int64): ParsePosition {
        if (let Some(map) <- lines) {
            let (line, column) = map.position(offset, byteColumn: true)
            return ParsePosition(Int32(line), Int32(column))
        }
        if (begins.isEmpty()) {
            return ParsePosition(1, 1)
        }
        var low = 0
        var high = begins.size - 1
        while (low < high) {
            let middle = (low + high + 1) / 2
            if (stream.span(middle).begin <= offset) {
                low = middle
            } else {
                high = middle - 1
            }
        }
        advancePosition(begins[low], stream.source.text[stream.span(low).begin..min(offset, stream.source.text.size)])
    }

    /* An end never belongs to the token that starts there. */
    func endOf(begin: Int64, end: Int64): ParsePosition {
        if (lines.isSome()) {
            return at(end)
        }
        advancePosition(at(begin), stream.source.text[begin..end])
    }
}

func advancePosition(from: ParsePosition, text: String): ParsePosition {
    var line = from.line
    var column = from.column
    for (byte in text) {
        if (byte == b'\n') {
            line++
            column = 1
        } else {
            column++
        }
    }
    ParsePosition(line, column)
}

/* A node of the concrete tree, or one of its tokens. Trivia stays in the token table. */
class GreenItem {
    let items = ArrayList<GreenItem>()
    GreenItem(let kind: Green, let token: ?ParsedToken) {}

    prop isNode: Bool {
        get() {
            token.isNone()
        }
    }

    func isToken(expected: CoreTokenKind): Bool {
        match (token) {
            case Some(value) => value.isKind(expected)
            case None => false
        }
    }

    prop first: ?ParsedToken {
        get() {
            if (token.isSome()) {
                return token
            }
            for (item in items) {
                if (let Some(found) <- item.first) {
                    return found
                }
            }
            None
        }
    }

    prop last: ?ParsedToken {
        get() {
            if (token.isSome()) {
                return token
            }
            for (i in items.size - 1..=0 : -1) {
                if (let Some(found) <- items[i].last) {
                    return found
                }
            }
            None
        }
    }

    prop begin: ParsePosition {
        get() {
            first?.pos ?? ParsePosition()
        }
    }

    prop end: ParsePosition {
        get() {
            last?.end ?? ParsePosition()
        }
    }
}

func isSplitOperator(kind: CoreTokenKind): Bool {
    kind == CoreTokenKind.GE || kind == CoreTokenKind.RSHIFT || kind == CoreTokenKind.RSHIFT_ASSIGN ||
        kind == CoreTokenKind.COALESCING
}

/* The tokens of a stream row. Operators that types may split are listed one character at a time. */
func rowTokens(stream: TokenStream, row: Int64, positions: SourcePositions): ArrayList<ParsedToken> {
    let result = ArrayList<ParsedToken>()
    let kind = stream.kind(row)
    let span = stream.span(row)
    let raw = stream.raw(row)
    if (isSplitOperator(kind)) {
        for (i in 0..raw.size) {
            let part = raw[i..i + 1]
            let code = if (part == ">") { CoreTokenKind.GT } else if (part == "=") { CoreTokenKind.ASSIGN } else {
                CoreTokenKind.QUEST
            }
            let begin = positions.at(span.begin).shift(i)
            let token = ParsedToken(UInt16(code.code), part, begin, begin.shift(1))
            token.row = row
            result.add(token)
        }
        return result
    }
    let token = ParsedToken(UInt16(kind.code), raw, positions.at(span.begin), positions.endOf(span.begin, span.end))
    token.row = row
    if (kind == CoreTokenKind.NL) {
        token.value = "\n"
    }
    var content = 0
    var fence = 1
    var hash = 0
    if (kind == CoreTokenKind.STRING_LITERAL) {
        content = 1
    } else if (kind == CoreTokenKind.JSTRING_LITERAL || kind == CoreTokenKind.RUNE_LITERAL) {
        content = 2
    } else if (kind == CoreTokenKind.RUNE_BYTE_LITERAL) {
        token.isSingleQuote = raw.size > 1 && raw[1] == b'\''
    } else if (kind == CoreTokenKind.MULTILINE_STRING && raw.size > 6) {
        fence = 3
        content = if (raw[3] == b'\r') { 5 } else { 4 }
    } else if (kind == CoreTokenKind.MULTILINE_RAW_STRING) {
        while (hash < raw.size && raw[hash] == b'#') {
            hash++
        }
        token.delimiterNum = UInt32(hash)
        fence = hash + 1
        content = fence
    }
    // A recovery row can end in a multibyte character instead of the closing quote.
    let opening = if (kind == CoreTokenKind.MULTILINE_STRING) { 0 } else { content - 1 }
    if (content > 0 && raw.size >= content + fence && raw[raw.size - fence] == raw[opening]) {
        token.value = raw[content..raw.size - fence]
        token.isSingleQuote = raw[opening] == b'\''
        addPieces(token, stream, row, span.begin + content, span.end - fence, positions)
    }
    result.add(token)
    result
}

private func addPieces(token: ParsedToken, stream: TokenStream, row: Int64, content: Int64, end: Int64,
    positions: SourcePositions): Unit {
    let holes = stream.interpolations(row)
    if (holes.isEmpty()) {
        return
    }
    let text = stream.source.text
    let multiLine = stream.kind(row) == CoreTokenKind.MULTILINE_STRING
    var from = content
    for (hole in holes) {
        let begin = hole.span(0).begin - 2
        let close = hole.span(hole.size - 1).begin
        if (begin < from || close >= end || text[begin] != b'$' || text[begin + 1] != b'{' || text[close] != b'}') {
            return
        }
        let stop = close + 1
        if (from != begin || (multiLine && positions.at(begin).column == 1)) {
            token.pieces.add(StringPiece(None, text[from..begin], positions.at(from), positions.at(begin)))
        }
        token.pieces.add(StringPiece(begin, text[begin..stop], positions.at(begin), positions.at(stop)))
        from = stop
    }
    token.pieces.add(StringPiece(None, text[from..end], positions.at(from), positions.at(end)))
}

/* Folds the flat parse events into one tree and keeps the token table the comments are attached from. */
class GreenTree {
    let root = GreenItem(Green.Root, None)
    let tokens = ArrayList<ParsedToken>()
    private let rows = ArrayList<ArrayList<ParsedToken>>()

    GreenTree(let result: ParseResult, let positions: SourcePositions) {
        let stream = result.stream
        for (row in 0..stream.size) {
            let parts = rowTokens(stream, row, positions)
            rows.add(parts)
            if (stream.kind(row) != CoreTokenKind.WHITESPACE) {
                tokens.add(all: parts)
            }
        }
        let open = ArrayList<GreenItem>([root])
        for (event in result.events) {
            match (event.kind) {
                case CoreEvent.StartNode where isModifierList(event.node) => open.add(open[open.size - 1])
                case CoreEvent.StartNode =>
                    let node = GreenItem(event.node, None)
                    open[open.size - 1].items.add(node)
                    open.add(node)
                case CoreEvent.FinishNode => open.remove(at: open.size - 1)
                case CoreEvent.Token => addToken(open[open.size - 1], event.index, event.offset, event.span(stream).end)
                case _ => ()
            }
        }
    }

    /* Modifiers are plain tokens of the declaration they belong to. */
    private static func isModifierList(kind: Green): Bool {
        match (kind) {
            case Green.Modifiers => true
            case _ => false
        }
    }

    private func addToken(parent: GreenItem, row: Int64, offset: Int64, end: Int64): Unit {
        let kind = result.stream.kind(row)
        if (TokenSpec.trivia(kind) || kind == CoreTokenKind.END) {
            return
        }
        let parts = rows[row]
        if (parts.size == 1) {
            parent.items.add(GreenItem(Green.Root, parts[0]))
            return
        }
        let begin = result.stream.span(row).begin
        for (i in offset..end - begin) {
            parent.items.add(GreenItem(Green.Root, parts[i]))
        }
    }

    /* Tokens between two rows, exclusive, as a macro receives them: with line breaks, without comments. */
    func tokensBetween(open: Int64, close: Int64): ArrayList<ParsedToken> {
        let collected = ArrayList<ParsedToken>()
        for (row in open + 1..close) {
            let kind = result.stream.kind(row)
            if (kind == CoreTokenKind.WHITESPACE || kind == CoreTokenKind.COMMENT) {
                continue
            }
            collected.add(all: rows[row])
        }
        collected
    }
}

func operatorTokenKind(binary: BinaryOpKind): CoreTokenKind {
    match (binary) {
        case BinaryOpKind.Exp => CoreTokenKind.EXP
        case BinaryOpKind.Mul => CoreTokenKind.MUL
        case BinaryOpKind.Div => CoreTokenKind.DIV
        case BinaryOpKind.Mod => CoreTokenKind.MOD
        case BinaryOpKind.Add => CoreTokenKind.ADD
        case BinaryOpKind.Sub => CoreTokenKind.SUB
        case BinaryOpKind.LShift => CoreTokenKind.LSHIFT
        case BinaryOpKind.RShift => CoreTokenKind.RSHIFT
        case BinaryOpKind.Lt => CoreTokenKind.LT
        case BinaryOpKind.Le => CoreTokenKind.LE
        case BinaryOpKind.Gt => CoreTokenKind.GT
        case BinaryOpKind.Ge => CoreTokenKind.GE
        case BinaryOpKind.Equal => CoreTokenKind.EQUAL
        case BinaryOpKind.NotEq => CoreTokenKind.NOTEQ
        case BinaryOpKind.BitAnd => CoreTokenKind.BITAND
        case BinaryOpKind.BitXor => CoreTokenKind.BITXOR
        case BinaryOpKind.BitOr => CoreTokenKind.BITOR
        case BinaryOpKind.And => CoreTokenKind.AND
        case BinaryOpKind.Or => CoreTokenKind.OR
        case BinaryOpKind.Coalescing => CoreTokenKind.COALESCING
        case BinaryOpKind.Pipeline => CoreTokenKind.PIPELINE
        case BinaryOpKind.Composition => CoreTokenKind.COMPOSITION
        case _ => throw IllegalArgumentException("Invalid binary operator kind.")
    }
}
