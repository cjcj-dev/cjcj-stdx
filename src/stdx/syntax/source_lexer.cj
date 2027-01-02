/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.*
import std.convert.Formattable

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

class StringPiece {
    StringPiece(let isExpr: Bool, let value: String, let begin: ParsePosition, let end: ParsePosition) {}
}

class ParsedToken {
    var delimiterNum: UInt32 = 0
    var isSingleQuote = false
    var pieces: ?ArrayList<StringPiece> = None

    ParsedToken(var kind: UInt16, var value: String, var pos: ParsePosition, var end: ParsePosition) {}

    prop hasEscape: Bool {
        get() {
            kind != TK_COMMENT && pos.line == end.line && pos.shift(value.size + 1) == end
        }
    }
}

// Index punctuation by its first byte, longest spelling first. Keep the
// spellings in TOKEN_TEXTS so token emission and recognition agree.
private let symbolsByByte = buildSymbolIndex()

private func buildSymbolIndex(): Array<Array<UInt16>> {
    let groups = Array<ArrayList<UInt16>>(128, {_ => ArrayList<UInt16>()})
    let kinds = ArrayList<UInt16>()
    for (kind in TK_DOT..=TK_EQUAL) {
        kinds.add(kind)
    }
    kinds.add(all: [TK_UPPERBOUND, TK_AT_EXCL, TK_DOUBLE_COLON])
    for (size in 3..=1 : -1) {
        for (kind in kinds) {
            let text = TOKEN_TEXTS[Int64(kind)]
            if (text.size == size) {
                groups[Int64(text[0])].add(kind)
            }
        }
    }
    Array<Array<UInt16>>(groups.size, {i => groups[i].toArray()})
}

// Converts source text to tokens. Newlines and comments are kept as tokens so that the parser can restore all trivia.
class SourceLexer {
    /* Macro tokens carry 'exclave' as an identifier, so text made from them must not turn it into a keyword. */
    var reservesExclave = true
    private let bytes: Array<UInt8>
    private let lineStarts = ArrayList<Int64>()
    private var at = 0
    private var success = true
    private var quoteParens = 0
    private var previousKind: UInt16 = TK_SENTINEL

    SourceLexer(private let text: String, private let base: ParsePosition, private let sink: DiagnosticSink) {
        bytes = text.toArray()
        lineStarts.add(0)
        for (i in 0..bytes.size) {
            if (bytes[i] == b'\n') {
                lineStarts.add(i + 1)
            }
        }
    }

    func tokenize(): ArrayList<ParsedToken> {
        let tokens = ArrayList<ParsedToken>()
        while (true) {
            success = true
            let token = scan()
            trackQuote(token.kind)
            tokens.add(token)
            if (token.kind == TK_END) {
                return tokens
            }
        }
        tokens
    }

    private func trackQuote(kind: UInt16): Unit {
        if (kind == TK_NL || kind == TK_COMMENT) {
            return
        }
        if (quoteParens > 0) {
            if (previousKind != TK_ILLEGAL) {
                if (kind == TK_LPAREN) {
                    quoteParens++
                } else if (kind == TK_RPAREN) {
                    quoteParens--
                }
            }
        } else if (kind == TK_LPAREN && previousKind == TK_QUOTE) {
            quoteParens = 1
        }
        previousKind = kind
    }

    private func position(offset: Int64): ParsePosition {
        var low = 0
        var high = lineStarts.size - 1
        while (low < high) {
            let mid = (low + high + 1) / 2
            if (lineStarts[mid] <= offset) {
                low = mid
            } else {
                high = mid - 1
            }
        }
        let column = offset - lineStarts[low]
        if (low == 0) {
            ParsePosition(base.line, base.column + Int32(column))
        } else {
            ParsePosition(base.line + Int32(low), Int32(column) + 1)
        }
    }

    private func peek(offset: Int64): UInt8 {
        if (offset < bytes.size) {
            bytes[offset]
        } else {
            0
        }
    }

    private func slice(begin: Int64, end: Int64): String {
        text[begin..end]
    }

    private func report(begin: Int64, end: Int64, message: String, hint: String): Unit {
        if (success) {
            sink.lexError(position(begin), position(end), message, hint)
            success = false
        }
    }

    /* The reported range covers the line break that cut the string short. */
    private func reportUnterminatedLine(begin: Int64, isJava: Bool): Unit {
        if (success) {
            let note = if (isJava) {
                ""
            } else {
                "consider using multi-line string if you intended to include '\\n' in string"
            }
            sink.lexError(position(begin), position(at).shift(1), "unterminated single-line string",
                "unterminated single-line string", note: note)
            success = false
        }
    }

    private func make(kind: UInt16, begin: Int64): ParsedToken {
        ParsedToken(kind, slice(begin, at), position(begin), position(at))
    }

    private func symbol(kind: UInt16): ParsedToken {
        let begin = at
        at += TOKEN_TEXTS[Int64(kind)].size
        ParsedToken(kind, TOKEN_TEXTS[Int64(kind)], position(begin), position(at))
    }

    // Decodes one code point; an invalid sequence yields None.
    private func decode(offset: Int64): ?(UInt32, Int64) {
        if (offset >= bytes.size) {
            return None
        }
        let first = UInt32(bytes[offset])
        if (first < 0x80) {
            return (first, 1)
        }
        let size = if (first >= 0xf0) {
            4
        } else if (first >= 0xe0) {
            3
        } else {
            2
        }
        if (first < 0xc2 || first >= 0xf8 || offset + size > bytes.size) {
            return None
        }
        var value = first & (if (size == 4) { 0x07u32 } else if (size == 3) { 0x0fu32 } else { 0x1fu32 })
        for (i in 1..size) {
            let next = UInt32(bytes[offset + i])
            if ((next & 0xc0) != 0x80) {
                return None
            }
            value = (value << 6) | (next & 0x3f)
        }
        (value, size)
    }

    private func charText(offset: Int64): String {
        if (offset >= bytes.size) {
            return "end of file"
        }
        match (bytes[offset]) {
            case b'\n' => "\\n"
            case b'\r' => "\\r"
            case _ => match (decode(offset)) {
                case Some((_, size)) => slice(offset, offset + size)
                case None => "\\x${bytes[offset].format("02x")}"
            }
        }
    }

    private func scan(): ParsedToken {
        while (at < bytes.size && (bytes[at] == b' ' || bytes[at] == b'\t' || bytes[at] == b'\f')) {
            at++
        }
        let begin = at
        if (at >= bytes.size) {
            return ParsedToken(TK_END, "", position(at), position(at))
        }
        let ch = bytes[at]
        let next = peek(at + 1)
        if (ch == b'\n' || (ch == b'\r' && next == b'\n')) {
            let start = position(at)
            at += if (ch == b'\n') { 1 } else { 2 }
            return ParsedToken(TK_NL, slice(begin, at), start, start.shift(1))
        }
        if (ch == b'b' && next == b'\'') {
            return scanRune(true)
        }
        if (ch == b'r' && (next == b'\'' || next == b'"')) {
            return scanRune(false)
        }
        if (ch == b'#') {
            return scanRawString()
        }
        if (ch == b'"' || ch == b'\'') {
            return scanQuoted()
        }
        if (ch == b'J' && next == b'"') {
            return scanSingleLine(1, true)
        }
        if (ch == b'`') {
            return scanBackquoted()
        }
        if (isDigit(ch) || (ch == b'.' && isDigit(next))) {
            return scanNumber()
        }
        if (ch == b'/' && (next == b'/' || next == b'*')) {
            return scanComment()
        }
        if (let Some((value, _)) <- decode(at)) {
            if (isIdentifierStart(value)) {
                scanIdentifierTail()
                let token = make(TK_IDENTIFIER, begin)
                if (ch < 0x80) {
                    token.kind = lookupKeyword(token.value)
                    if (token.kind == TK_EXCLAVE && !reservesExclave) {
                        token.kind = TK_IDENTIFIER
                    }
                }
                return token
            }
        }
        scanSymbol()
    }

    private static func isDigit(ch: UInt8): Bool {
        ch >= b'0' && ch <= b'9'
    }

    private static func isHexDigit(ch: UInt8): Bool {
        isDigit(ch) || (ch >= b'a' && ch <= b'f') || (ch >= b'A' && ch <= b'F')
    }

    private static func isWordByte(ch: UInt8): Bool {
        isDigit(ch) || (ch >= b'a' && ch <= b'z') || (ch >= b'A' && ch <= b'Z')
    }

    private func scanIdentifierTail(): Unit {
        while (let Some((value, size)) <- decode(at)) {
            if (!isIdentifierContinue(value)) {
                if (value >= 0x80) {
                    report(at, at + 1, "illegal Unicode character '${charText(at)}'", "illegal Unicode character")
                    at += size
                }
                return
            }
            at += size
        }
    }

    private func scanBackquoted(): ParsedToken {
        let begin = at
        var kind = TK_IDENTIFIER
        at++
        while (true) {
            match (decode(at)) {
                case Some((value, _)) where isIdentifierStart(value) => scanIdentifierTail()
                case _ =>
                    report(at, at + 1, "expected identifier, found '${charText(at)}'", "expected identifier here")
                    break
            }
            let ch = peek(at)
            if (ch == b'.' || ch == b'-' || ch == b' ') {
                kind = TK_PACKAGE_IDENTIFIER
                at++
                continue
            }
            break
        }
        if (peek(at) == b'`') {
            at++
        } else {
            report(at, at + 1, "expected '`', found '${charText(at)}'", "expected '`' here")
            while (at < bytes.size && bytes[at] != b'`' && bytes[at] != b' ' && bytes[at] != b'\n' && bytes[at] != b'\r') {
                at++
            }
        }
        make(kind, begin)
    }

    private func scanComment(): ParsedToken {
        let begin = at
        skipComment()
        make(TK_COMMENT, begin)
    }

    private func skipComment(): Unit {
        let begin = at
        at += 2
        if (bytes[begin + 1] == b'/') {
            while (at < bytes.size && !atLineEnd()) {
                at++
            }
            return
        }
        var level = 1
        while (at < bytes.size && level > 0) {
            if (bytes[at] == b'*' && peek(at + 1) == b'/') {
                level--
                at += 2
            } else if (bytes[at] == b'/' && peek(at + 1) == b'*') {
                level++
                at += 2
            } else {
                at++
            }
        }
        if (level > 0) {
            report(begin, at, "unterminated block comment", "unterminated block comment")
        }
    }

    private func atLineEnd(): Bool {
        bytes[at] == b'\n' || (bytes[at] == b'\r' && peek(at + 1) == b'\n')
    }

    private func scanEscape(): Unit {
        let begin = at
        at++
        let ch = peek(at)
        match (ch) {
            case b't' | b'b' | b'r' | b'n' | b'f' | b'v' | b'0' | b'\'' | b'"' | b'\\' | b'$' => at++
            case b'u' =>
                at++
                if (peek(at) != b'{') {
                    report(at, at + 1, "expected '{' in Unicode escape, found '${charText(at)}'", "expected '{' here")
                    return
                }
                at++
                let digits = at
                while (isHexDigit(peek(at))) {
                    at++
                }
                if (at == digits || at - digits > 8 || peek(at) != b'}') {
                    report(begin, at, "expected '}' after hexadecimal digits in Unicode escape", "expected '}' here")
                    return
                }
                at++
            case _ =>
                report(begin, at + 1, "unrecognized escape '\\${charText(at)}'", "unrecognized escape")
        }
    }

    private func scanRune(isByte: Bool): ParsedToken {
        let begin = at
        let quoteChar = bytes[at + 1]
        at += 2
        let content = at
        if (at < bytes.size && bytes[at] == b'\\') {
            scanEscape()
        } else if (at < bytes.size && bytes[at] != quoteChar && !atLineEnd()) {
            at += if (let Some((_, size)) <- decode(at)) { size } else { 1 }
        } else {
            report(begin, at + 1, "expected character in character literal", "expected character here")
        }
        if (peek(at) != quoteChar) {
            while (at < bytes.size && bytes[at] != quoteChar && !atLineEnd()) {
                at++
            }
            if (peek(at) != quoteChar) {
                report(begin, at, "unterminated character literal", "unterminated character literal")
                return ParsedToken(TK_RUNE_LITERAL, slice(content, at), position(begin), position(at))
            }
            report(begin, at + 1, "too many characters in character literal", "too many characters")
        }
        let value = slice(content, at)
        at++
        let token = if (isByte) {
            ParsedToken(TK_RUNE_BYTE_LITERAL, slice(begin, at), position(begin), position(at))
        } else {
            ParsedToken(TK_RUNE_LITERAL, value, position(begin), position(at))
        }
        token.isSingleQuote = quoteChar == b'\''
        token
    }

    private func scanRawString(): ParsedToken {
        let begin = at
        while (peek(at) == b'#') {
            at++
        }
        let count = at - begin
        let quoteChar = peek(at)
        if (quoteChar == b'"' || quoteChar == b'\'') {
            at++
            while (at < bytes.size) {
                if (bytes[at] == quoteChar && closesRaw(at + 1, count)) {
                    let value = slice(begin + count + 1, at)
                    at += count + 1
                    let token = ParsedToken(TK_MULTILINE_RAW_STRING, value, position(begin), position(at))
                    token.delimiterNum = UInt32(count)
                    token.isSingleQuote = quoteChar == b'\''
                    return token
                }
                at++
            }
        }
        if (quoteParens > 0) {
            at = begin
            return symbol(TK_HASH)
        }
        if (at >= bytes.size && (quoteChar == b'"' || quoteChar == b'\'')) {
            report(begin, at, "unterminated raw string", "unterminated raw string")
        } else {
            report(at, at + 1, "expected '#', '\"' or ''' in raw string, found '${charText(at)}'",
                "expected '#', '\"' or ''' here")
        }
        ParsedToken(TK_MULTILINE_RAW_STRING, "", position(begin), position(at))
    }

    private func closesRaw(offset: Int64, count: Int64): Bool {
        for (i in 0..count) {
            if (peek(offset + i) != b'#') {
                return false
            }
        }
        true
    }

    private func scanQuoted(): ParsedToken {
        if (peek(at + 1) == bytes[at] && peek(at + 2) == bytes[at]) {
            return scanMultiLine()
        }
        scanSingleLine(0, false)
    }

    private func scanSingleLine(prefix: Int64, isJava: Bool): ParsedToken {
        let begin = at
        let kind = if (isJava) { TK_JSTRING_LITERAL } else { TK_STRING_LITERAL }
        let quoteChar = bytes[at + prefix]
        at += prefix + 1
        let content = at
        let pieces = ArrayList<StringPiece>()
        var pieceBegin = at
        while (true) {
            if (at >= bytes.size || atLineEnd()) {
                reportUnterminatedLine(begin + prefix, isJava)
                let token = ParsedToken(kind, slice(begin, at), position(begin), position(at))
                token.pieces = pieces
                return token
            }
            let ch = bytes[at]
            if (ch == quoteChar) {
                break
            }
            if (ch == b'\\') {
                scanEscape()
            } else if (ch == b'$' && peek(at + 1) == b'{' && !isJava) {
                pieceBegin = scanInterpolation(pieceBegin, pieces, false)
            } else {
                at++
            }
        }
        pieces.add(StringPiece(false, slice(pieceBegin, at), position(pieceBegin), position(at)))
        let value = slice(content, at)
        at++
        let token = ParsedToken(kind, value, position(begin), position(at))
        token.isSingleQuote = quoteChar == b'\''
        token.pieces = pieces
        token
    }

    private func scanMultiLine(): ParsedToken {
        let begin = at
        let quoteChar = bytes[at]
        at += 3
        if (at < bytes.size && atLineEnd()) {
            at += if (bytes[at] == b'\n') { 1 } else { 2 }
        } else {
            report(at, at + 1, "multi-line string must start from a new line", "expected new line here")
        }
        let content = at
        let pieces = ArrayList<StringPiece>()
        var pieceBegin = at
        while (true) {
            if (at >= bytes.size) {
                report(begin, at, "unterminated multi-line string", "unterminated multi-line string")
                let token = ParsedToken(TK_MULTILINE_STRING, slice(begin, at), position(begin), position(at))
                token.pieces = pieces
                return token
            }
            let ch = bytes[at]
            if (ch == quoteChar && peek(at + 1) == quoteChar && peek(at + 2) == quoteChar) {
                break
            }
            if (ch == b'\\') {
                scanEscape()
            } else if (ch == b'$' && peek(at + 1) == b'{') {
                pieceBegin = scanInterpolation(pieceBegin, pieces, true)
            } else {
                at++
            }
        }
        pieces.add(StringPiece(false, slice(pieceBegin, at), position(pieceBegin), position(at)))
        let value = slice(content, at)
        at += 3
        let token = ParsedToken(TK_MULTILINE_STRING, value, position(begin), position(at))
        token.isSingleQuote = quoteChar == b'\''
        token.pieces = pieces
        token
    }

    // Consumes '${ ... }' and returns the offset where the following literal piece starts.
    private func scanInterpolation(pieceBegin: Int64, pieces: ArrayList<StringPiece>, multiLine: Bool): Int64 {
        let begin = at
        if (pieceBegin != begin || (multiLine && position(begin).column == 1)) {
            pieces.add(StringPiece(false, slice(pieceBegin, begin), position(pieceBegin), position(begin)))
        }
        at += 2
        if (!skipBalanced(multiLine)) {
            report(begin, at + 1, "unterminated string interpolation", "unterminated string interpolation")
            return at
        }
        pieces.add(StringPiece(true, slice(begin, at), position(begin), position(at)))
        at
    }

    private func skipBalanced(multiLine: Bool): Bool {
        while (at < bytes.size) {
            let ch = bytes[at]
            if (ch == b'}') {
                at++
                return true
            }
            if (!multiLine && atLineEnd()) {
                return false
            }
            if (ch == b'{') {
                at++
                if (!skipBalanced(multiLine)) {
                    return false
                }
            } else if (ch == b'"' || ch == b'\'') {
                scanQuoted()
            } else if (ch == b'#' && (peek(at + 1) == b'#' || peek(at + 1) == b'"' || peek(at + 1) == b'\'')) {
                scanRawString()
            } else if (ch == b'/' && (peek(at + 1) == b'/' || peek(at + 1) == b'*')) {
                skipComment()
            } else {
                at++
            }
        }
        false
    }

    private func scanDigits(isHex: Bool): Bool {
        let begin = at
        while (peek(at) == b'_' || isDigit(peek(at)) || (isHex && isHexDigit(peek(at)))) {
            at++
        }
        at > begin
    }

    private func scanNumber(): ParsedToken {
        let begin = at
        var kind = TK_INTEGER_LITERAL
        var isHex = false
        var isPrefixed = false
        if (bytes[at] == b'0') {
            match (peek(at + 1)) {
                case b'x' | b'X' =>
                    isHex = true
                    isPrefixed = true
                case b'o' | b'O' | b'b' | b'B' => isPrefixed = true
                case _ => ()
            }
        }
        if (isPrefixed) {
            at += 2
            let digits = at
            if (!scanDigits(isHex) || bytes[digits] == b'_') {
                report(digits, digits + 1, "expected digit, found '${charText(digits)}'", "expected digit here")
            }
            checkDigits(digits, peek(begin + 1))
        } else {
            scanDigits(false)
            if (bytes[begin] == b'0' && isDigit(peek(begin + 1)) && peek(at) != b'.' && peek(at) != b'e' && peek(at) != b'E') {
                report(begin, begin + 1, "integer literal cannot start with '0'", "")
            }
        }
        if (peek(at) == b'.' && (isDigit(peek(at + 1)) || (isHex && isHexDigit(peek(at + 1))))) {
            kind = TK_FLOAT_LITERAL
            at++
            scanDigits(isHex)
        }
        let exponent = peek(at)
        if ((!isHex && (exponent == b'e' || exponent == b'E')) || (isHex && (exponent == b'p' || exponent == b'P'))) {
            kind = TK_FLOAT_LITERAL
            at++
            if (peek(at) == b'-' || peek(at) == b'+') {
                at++
            }
            if (!scanDigits(false)) {
                report(at, at + 1, "expected digit, found '${charText(at)}'", "expected digit here")
            }
        } else if (isHex && kind == TK_FLOAT_LITERAL) {
            report(at, at + 1, "expected exponent part in hexadecimal float literal", "expected exponent part here")
        }
        let suffixBegin = at
        // A second fraction belongs to the literal as well, so 1.0.1 is one malformed number.
        while (isWordByte(peek(at)) || peek(at) == b'_' || (peek(at) == b'.' && isDigit(peek(at + 1)))) {
            at++
        }
        if (at > suffixBegin) {
            match (slice(suffixBegin, at)) {
                case "i8" | "i16" | "i32" | "i64" | "u8" | "u16" | "u32" | "u64" where kind == TK_INTEGER_LITERAL => ()
                case "f16" | "f32" | "f64" where !isPrefixed => kind = TK_FLOAT_LITERAL
                case suffix =>
                    report(suffixBegin, at, "unknown suffix '${suffix}' for number literal", "unknown suffix '${suffix}'")
                    // Only a malformed type suffix spoils the token; other trailing text is reported and dropped.
                    if (suffix.startsWith("i") || suffix.startsWith("u") || suffix.startsWith("f")) {
                        kind = TK_ILLEGAL
                    }
            }
        }
        make(kind, begin)
    }

    private func checkDigits(begin: Int64, prefix: UInt8): Unit {
        let limit = match (prefix) {
            case b'b' | b'B' => b'1'
            case b'o' | b'O' => b'7'
            case _ => return
        }
        for (i in begin..at) {
            if (bytes[i] != b'_' && bytes[i] > limit) {
                let name = if (limit == b'1') { "binary" } else { "octal" }
                report(i, i + 1, "unexpected digit '${charText(i)}' in ${name}", "unexpected digit")
            }
        }
    }

    private func scanSymbol(): ParsedToken {
        let begin = at
        let ch = bytes[at]
        if (ch == b'$') {
            return scanDollar()
        }
        if (ch == b'\\') {
            match (peek(at + 1)) {
                case b'$' | b'@' | b'(' | b')' | b'[' | b']' =>
                    at++
                    return make(TK_ILLEGAL, begin)
                case _ => ()
            }
        }
        // '>' and '?' sequences stay split; the parser joins them where the grammar calls for an operator.
        if (ch == b'>') {
            return symbol(TK_GT)
        }
        if (ch == b'?') {
            return symbol(TK_QUEST)
        }
        if (ch == b'!' && peek(at + 1) == b'i' && peek(at + 2) == b'n' && (peek(at + 3) == b' ' || peek(at + 3) == b'\r' ||
            peek(at + 3) == b'\n')) {
            return symbol(TK_NOT_IN)
        }
        if (ch < 0x80) {
            for (kind in symbolsByByte[Int64(ch)]) {
                let text = TOKEN_TEXTS[Int64(kind)]
                if (text.size == 1 || (peek(at + 1) == text[1] && (text.size == 2 || peek(at + 2) == text[2]))) {
                    return symbol(kind)
                }
            }
        }
        report(begin, begin + 1, "unknown start of token: '${charText(begin)}'",
            "unknown start of token: '${charText(begin)}'")
        at += if (let Some((_, size)) <- decode(at)) { size } else { 1 }
        make(TK_ILLEGAL, begin)
    }

    private func scanDollar(): ParsedToken {
        let begin = at
        if (peek(at + 1) == b'`') {
            at++
            scanBackquoted()
            return make(TK_DOLLAR_IDENTIFIER, begin)
        }
        if (let Some((value, _)) <- decode(at + 1)) {
            if (isIdentifierStart(value)) {
                at++
                scanIdentifierTail()
                let name = slice(begin + 1, at)
                if (name == "_" || lookupKeyword(name) != TK_IDENTIFIER) {
                    let found = if (name == "_") { "symbol '_'" } else { "keyword '${name}'" }
                    report(begin + 1, at, "expected identifier after '$', found ${found}", "expected identifier here")
                }
                return make(TK_DOLLAR_IDENTIFIER, begin)
            }
        }
        symbol(TK_DOLLAR)
    }
}
