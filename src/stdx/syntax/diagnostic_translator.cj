/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{ParseResult, TokenSpec, TokenStream}
import cjsyntax.{Diagnostic as CoreDiagnostic, EventKind as CoreEvent, SyntaxKind as Green, TokenKind as K}
import std.collection.ArrayList

/* A syntax node whose events are being read. */
class OpenNode {
    var opener = -1
    var discardsLine = false
    var reportsBrace = false
    var misplaced = false

    OpenNode(let kind: Green, let previous: Int64) {}

    /* Whether the node is a list of statements or declarations, where a line break ends recovery. */
    prop isList: Bool {
        get() {
            match (kind) {
                case Green.Block | Green.Lambda | Green.MemberList | Green.File | Green.Root => true
                case _ => false
            }
        }
    }
}

/*
 * Words the problems found by the shared syntax core the way this package reports them: each names what was
 * found, and points at the token that made the missing part necessary.
 */
class DiagnosticTranslator {
    private let stream: TokenStream
    private let open = ArrayList<OpenNode>()
    private var last = -1
    private var annotationBegin = -1
    private var annotationEnd = -1
    private var operatorModifier = -1
    private var suffixEnd = -1
    private var rejected = 0..0
    private var unclosedAt = -1
    private var abandoned = false
    private var finished = Green.Root

    DiagnosticTranslator(private let result: ParseResult, private let positions: SourcePositions,
        private let sink: DiagnosticSink, private let textInput: Bool) {
        stream = result.stream
    }

    func report(nested!: Bool = false): Unit {
        for (event in result.events) {
            match (event.kind) {
                case CoreEvent.StartNode => open.add(OpenNode(event.node, last))
                case CoreEvent.FinishNode =>
                    let node = open.remove(at: open.size - 1)
                    abandoned = abandoned || (open.isEmpty() && node.discardsLine)
                    finishNode(node)
                case CoreEvent.Token => visit(event.index)
                case CoreEvent.Error where !abandoned && !open.iterator().any({node => node.discardsLine}) =>
                    // Lexical errors propagate to the outer stream. Parser errors inside a
                    // literal need the interpolation's own event stack and preceding token.
                    let problem = result.diagnostics[event.index]
                    if (event.index < stream.diagnostics.size) {
                        if (!nested) { translate(problem) }
                    } else if (last < 0 || problem.span.begin >= stream.span(last).end ||
                        stream.interpolations(last).isEmpty()) {
                        translate(problem)
                    }
                case _ => ()
            }
        }
        for (hole in result.interpolations) {
            let translator = DiagnosticTranslator(hole, positions, sink, textInput)
            translator.report(nested: true)
            if (translator.abandoned) {
                let close = positions.at(hole.stream.span(hole.stream.size - 1).begin)
                sink.error(close, close.shift(1), "expected expression or declaration, found '}'",
                    "expected expression or declaration here")
            }
        }
    }

    private func finishNode(node: OpenNode): Unit {
        match (node.kind) {
            case Green.VArrayType =>
                // Only a reference in expression position needs a constructor argument list.
                if (let Green.Reference <- open[open.size - 1].kind && !isTypeHead(last, allowMember: false)) {
                    expected("'('", following(last))
                }
            case Green.Annotation => annotationEnd = last
            case Green.Parameter where node.misplaced =>
                sink.error(beginOf(following(node.previous)), endOf(last), "unnamed parameters must come before named parameters", "")
            case _ => ()
        }
        finished = node.kind
    }

    private func isTypeHead(row: Int64, allowMember!: Bool): Bool {
        match (owner()) {
            case Green.Call => stream.kind(following(row)) == K.LPAREN
            case Green.Member => allowMember && stream.kind(following(row)) == K.DOT
            case _ => false
        }
    }

    private func visit(row: Int64): Unit {
        let kind = stream.kind(row)
        if (kind == K.NL || kind == K.SEMI) {
            resume()
        }
        if (TokenSpec.trivia(kind) || kind == K.END) {
            return
        }
        let node = open[open.size - 1]
        match (node.kind) {
            case Green.Reference where kind.code >= K.INT8.code && kind.code <= K.UNIT.code =>
                // A primitive is a conversion head or a member qualifier, never a value.
                if (!isTypeHead(row, allowMember: true)) {
                    if (last >= 0 && (stream.kind(last) == K.LPAREN || stream.kind(last) == K.COMMA)) {
                        expectedAfter("expression", "after '${stream.raw(last)}'", row, explained: false)
                    } else {
                        missingExpression(row)
                    }
                }
            case Green.AsmOperand where last == node.previous && last >= 0 =>
                expectedAfter("expression", "after ','", row, explained: false)
            case _ => ()
        }
        if (kind == K.LPAREN || kind == K.LSQUARE || kind == K.LCURL) {
            node.opener = row
        }
        if (kind == K.RCURL && node.reportsBrace) {
            expected("expression or declaration", row)
        }
        if (kind == K.COLON && isParenthesised(node)) {
            unclosed("')'", row)
        }
        if (kind == K.RCURL && isEmptyMatch(node)) {
            expected("keyword 'case'", row)
        }
        if (kind == K.LCURL && last >= 0 && stream.kind(last) == K.FOREIGN && !isInFile()) {
            expected("declaration", row)
        }
        if (kind == K.THISTYPE && !allowsThisType()) {
            let message = "'This' type is not allowed here"
            sink.error(beginOf(row), endOf(row), message, message)
        }
        if (kind == K.AT) {
            annotationBegin = row
        }
        if (kind == K.OPERATOR) {
            operatorModifier = row
        }
        if (kind == K.LPAREN && operatorModifier <= node.previous && isFunctionName(node)) {
            // Only an operator function can be called `()`.
            missingName(row)
            discardLine(false)
        }
        last = row
        if (textInput && kind == K.IDENTIFIER && isReservedName(stream.raw(row))) {
            checkReserved(node)
        }
    }

    private func isParenthesised(node: OpenNode): Bool {
        match (node.kind) {
            case Green.Tuple | Green.Paren => node.opener >= 0
            case _ => false
        }
    }

    private func isEmptyMatch(node: OpenNode): Bool {
        match (node.kind) {
            case Green.MatchExpr => last == node.opener
            case _ => false
        }
    }

    private func isInFile(): Bool {
        for (node in open) {
            match (node.kind) {
                case Green.File => return true
                case _ => ()
            }
        }
        false
    }

    /* `This` stands for the class of a member function, and only as its result. */
    private func allowsThisType(): Bool {
        var i = open.size - 1
        while (i > 0) {
            match (open[i].kind) {
                case Green.Type | Green.RefType | Green.PrimitiveType | Green.OptionalType => i--
                case Green.FuncDecl => break
                case Green.Reference => return true
                case _ => return false
            }
        }
        for (k in 0..i) {
            match (open[k].kind) {
                case Green.MemberList => return true
                case _ => ()
            }
        }
        false
    }

    private func isMemberList(): Bool {
        match (open[open.size - 1].kind) {
            case Green.MemberList => true
            case _ => false
        }
    }

    private func isFunctionName(node: OpenNode): Bool {
        match (node.kind) {
            case Green.FuncDecl => last >= 0 && stream.kind(last) == K.FUNC
            case _ => false
        }
    }

    /* `exclave` needs a block or a declaration. */
    private func checkReserved(node: OpenNode): Unit {
        match (node.kind) {
            case Green.Reference => expected(if (isStatement()) { "declaration" } else { "'{'" }, following(last))
            case Green.VarPattern =>
                let name = last
                last = preceding(name)
                expectedAfter("identifier or pattern", "after '${stream.raw(last)}'", name, explained: false)
                last = name
                discardLine(false)
            case _ => ()
        }
    }

    private func isStatement(): Bool {
        open.size > 1 && (match (open[open.size - 2].kind) {
            case Green.Statement => true
            case _ => false
        })
    }

    /* Everything up to the end of the line belongs to the problem just reported. */
    private func discardLine(reportsBrace: Bool): Unit {
        for (i in open.size - 1..=0 : -1 where open[i].isList) {
            open[i].discardsLine = true
            open[i].reportsBrace = reportsBrace
            return
        }
        abandoned = true
    }

    private func resume(): Unit {
        for (i in open.size - 1..=0 : -1 where open[i].isList) {
            open[i].discardsLine = false
            open[i].reportsBrace = false
            return
        }
    }

    private func following(row: Int64): Int64 {
        var next = row + 1
        while (next < stream.size - 1 && TokenSpec.trivia(stream.kind(next))) {
            next++
        }
        min(next, stream.size - 1)
    }

    private func preceding(row: Int64): Int64 {
        var previous = row - 1
        while (previous > 0 && TokenSpec.trivia(stream.kind(previous))) {
            previous--
        }
        max(previous, 0)
    }

    private func rowAt(offset: Int64): Int64 {
        var row = max(last, 0)
        while (row < stream.size - 1 && stream.span(row).begin < offset) {
            row++
        }
        row
    }

    /* The node a missing part belongs to. */
    private func owner(): Green {
        for (i in open.size - 1..=0 : -1) {
            match (open[i].kind) {
                case Green.Invalid | Green.Reference => continue
                case kind => return kind
            }
        }
        Green.Root
    }

    private func translate(problem: CoreDiagnostic): Unit {
        let begin = problem.span.begin
        if (rejected.start <= begin && begin < rejected.end) {
            return
        }
        let found = rowAt(begin)
        if (found == unclosedAt) {
            return
        }
        match (problem.message) {
            // Left to later stages: the tree is complete without any of these.
            case "expected catch or finally" | "expected function body" | "empty interpolation" |
                "expected more than one tuple field" => ()
            case "expected newline or semicolon" where isMemberList() => ()
            case "expected newline or semicolon" =>
                expected("';' or '<NL>'", found)
                discardLine(true)
            case "expected lambda arrow" => expected("'=>' in lambda expression", found)
            case "expected function type arrow" => expected("'->'", found)
            case "expected get or set" => expected("'get' or 'set'", found)
            case "expected block" => expected("'{'", found)
            case "expected identifier" | "expected parameter name" => missingName(found)
            case "expected expression" => missingExpression(found)
            case "expected pattern" | "expected binding pattern" => missingPattern(found)
            case "expected declaration" | "declaration not allowed in this scope" => missingDeclaration(found)
            case "expected type or initializer" =>
                let end = endOf(last)
                sink.error(end, end.shift(1), "variable declaration '${stream.raw(last)}' needs either type or initializer",
                    "expected type or initializer here")
            case "expected ')'" | "expected ']'" | "expected '}'" where open[open.size - 1].opener >= 0 =>
                unclosed(problem.message[9..], found)
            case "expected '('" => missingHeader(found)
            case "unnamed parameter after named parameter" => open[open.size - 1].misplaced = true
            case "invalid assignment target" where !finishedAssignment() => ()
            case "non-associative operators require parentheses" where isAssignment(found) && !finishedAssignment() => ()
            case "non-associative operators require parentheses" | "invalid assignment target" where chains() =>
                let operatorText = stream.raw(found)
                let family = if (finishedAssignment()) {
                    "assignment"
                } else if (operatorText == "==" || operatorText == "!=") {
                    "equality"
                } else {
                    "comparison"
                }
                sink.error(beginOf(found), endOf(found), "${family} operators cannot be chained", "")
            case "multiple decimal points" => unknownSuffix(problem.span.end)
            case "unterminated literal" => unterminated(begin, problem.span.end)
            case "empty match case" => expected("expression or declaration", found)
            case "expected one character" =>
                let message = if (problem.span.end - begin <= 3) {
                    "expected character in character literal"
                } else {
                    "too many characters in character literal"
                }
                sink.lexError(positions.at(begin), positions.endOf(begin, problem.span.end), message, message)
            case "expected newline after triple quote" =>
                rejected = begin..problem.span.end
                let start = positions.at(begin + 3)
                let message = "multi-line string must start from a new line"
                sink.lexError(start, start.shift(1), message, message)
            case "expected digit" | "expected digit after base prefix" => missingDigit(begin, problem.span.end)
            case "invalid identifier start" | "unexpected character" =>
                rejected = begin..problem.span.end
                let start = positions.at(begin)
                let message = "unknown start of token: '${stream.source.text[begin..problem.span.end]}'"
                sink.lexError(start, start.shift(1), message, message)
            case message where message.startsWith("expected ") => expected(message[9..], found)
            case message =>
                sink.error(positions.at(begin), positions.endOf(begin, problem.span.end), message, message)
        }
    }

    private func isAssignment(row: Int64): Bool {
        match (stream.raw(row)) {
            case "==" | "!=" | "<=" | ">=" => false
            case text => text.endsWith("=")
        }
    }

    private func finishedAssignment(): Bool {
        match (finished) {
            case Green.Assignment => true
            case _ => false
        }
    }

    /* Whether the left operand is itself the result of an operator. */
    private func chains(): Bool {
        match (finished) {
            case Green.Assignment | Green.Binary | Green.Cast | Green.RangeExpr => true
            case _ => false
        }
    }

    private func missingHeader(found: Int64): Unit {
        match (owner()) {
            case Green.IfExpr | Green.WhileExpr | Green.DoWhile | Green.ForExpr | Green.MatchExpr =>
                expectedAfter("'('", "after '${stream.raw(last)}'", found, explained: false)
                discardLine(false)
            case Green.Synchronized =>
                expected("'('", found)
                discardLine(false)
            case _ => expected("'('", found)
        }
    }

    private func missingName(found: Int64): Unit {
        let previous = if (last < 0) { "" } else { stream.raw(last) }
        match (owner()) {
            case Green.Member => expectedAfter("a member name", "after '.' in qualified name", found)
            case Green.Parameter => expectedAfter("a argument name", "after '${previous}' in parameter list", found)
            case Green.FuncDecl | Green.MacroDecl | Green.ClassDecl | Green.StructDecl | Green.InterfaceDecl |
                Green.EnumDecl | Green.TypeAlias | Green.PropDecl =>
                expectedAfter("a ${previous} name", "after keyword '${previous}'", found)
            case Green.Annotation | Green.MacroCall => expected("identifier after '@'", found)
            case Green.Import | Green.ImportGroup => expected("identifier in import", found)
            case Green.Alias => expected("identifier after 'as'", found)
            case Green.TypeParameters => expected("identifier in generic parameter", found)
            case Green.EnumCase where previous == "{" => expected("a enum value name at beginning of enum body", found)
            case Green.EnumCase => expected("identifier in enum constructor", found)
            case _ where previous == "." => expected("identifier after '.' in qualified name", found)
            case _ => expected("identifier", found)
        }
    }

    private func missingExpression(found: Int64): Unit {
        match (owner()) {
            case Green.Binary | Green.Prefix | Green.Assignment | Green.RangeExpr | Green.VarDecl where last >= 0 =>
                expectedAfter("expression", "after '${stream.raw(last)}'", found, explained: false)
            case Green.Statement => expected("expression or declaration", found)
            case _ => expected("expression", found)
        }
    }

    private func missingPattern(found: Int64): Unit {
        match (owner()) {
            case Green.VarDecl =>
                expectedAfter("identifier or pattern", "after '${stream.raw(last)}'", found, explained: false)
                discardLine(false)
            case _ => expected("pattern", found)
        }
    }

    private func missingDeclaration(found: Int64): Unit {
        let kind = stream.kind(found)
        if (kind == K.RPAREN || kind == K.RSQUARE || kind == K.RCURL) {
            sink.error(beginOf(found), endOf(found), "unmatched delimiter: '${stream.raw(found)}'", "unmatched delimiter")
            return
        }
        if (annotationEnd > annotationBegin && annotationBegin >= 0) {
            let name = stream.raw(following(annotationBegin))
            if (isOverflowAnnotation(name)) {
                let target = stream.raw(found)
                sink.error(beginOf(annotationBegin), endOf(annotationEnd), "unexpected annotation '@${name}' on ${target}",
                    "unexpected annotation here", related: RelatedRange(beginOf(found), endOf(found), "on ${target}"))
            }
        }
        expected("declaration", found)
    }

    private func unclosed(close: String, found: Int64): Unit {
        let node = open[open.size - 1]
        let opener = node.opener
        unclosedAt = found
        if (stream.kind(found) == K.END) {
            if (sink.hasGrammaticalError) {
                return
            }
            if (last == opener || stream.kind(last) == K.COMMA) {
                missingElement(node, found)
                return
            }
        }
        let text = stream.raw(opener)
        let end = endOf(last)
        sink.error(end, end.shift(1), "unclosed delimiter: '${text}'", "expected ${close} here",
            related: RelatedRange(beginOf(opener), endOf(opener), "to match this opening '${text}'"))
    }

    private func missingElement(node: OpenNode, found: Int64): Unit {
        match (node.kind) {
            case Green.Parameters => expectedAfter("a argument name", "after '${stream.raw(last)}' in parameter list", found)
            case _ where last == node.opener => expected("expression", found)
            case _ => expectedAfter("expression", "after ','", found, explained: false)
        }
    }

    /* A number such as `0x` lacks the digits its prefix announces. */
    private func missingDigit(begin: Int64, end: Int64): Unit {
        let text = stream.source.text
        let at = min(begin + 2, text.size)
        rejected = begin..max(end, at + 1)
        let found = text[at..].runes().next()?.toString() ?? "end of file"
        sink.lexError(positions.at(at), positions.at(at).shift(1), "expected digit, found '${found}'", "expected digit")
    }

    /* Whatever continues a complete number literal is taken for its suffix. */
    private func unknownSuffix(begin: Int64): Unit {
        if (begin < suffixEnd) {
            return
        }
        let text = stream.source.text
        var end = begin
        while (end < text.size && (text[end] == b'.' || text[end].isAsciiNumberOrLetter() || text[end] == b'_')) {
            end++
        }
        suffixEnd = end
        let message = "unknown suffix '${text[begin..end]}' for number literal"
        sink.lexError(positions.at(begin), positions.endOf(begin, end), message, message)
    }

    private func unterminated(begin: Int64, end: Int64): Unit {
        let text = stream.source.text[begin..end]
        let opening = text.indexOf("\"") ?? text.indexOf("'") ?? 0
        let isMultiLine = text[opening..].startsWith("\"\"\"") || text[opening..].startsWith("\'\'\'")
        let message = if (text.startsWith("r")) {
            "unterminated character literal"
        } else if (isMultiLine) {
            "unterminated multi-line string"
        } else {
            "unterminated single-line string"
        }
        let note = if (opening == 0 && !isMultiLine) {
            "consider using multi-line string if you intended to include '\\n' in string"
        } else {
            ""
        }
        sink.lexError(positions.at(begin + opening), positions.endOf(begin, end).shift(1), message, message, note: note)
    }

    private func expected(what: String, found: Int64): Unit {
        let (begin, end) = range(found)
        sink.error(begin, end, "expected ${what}, found ${describe(found)}", "expected ${what} here")
    }

    private func expectedAfter(what: String, context: String, found: Int64, explained!: Bool = true): Unit {
        let (begin, end) = range(found)
        sink.error(begin, end, "expected ${what} ${context}, found ${describe(found)}", "expected ${what} here",
            related: RelatedRange(beginOf(last), endOf(last), if (explained) { context } else { "" }))
    }

    /* At the end of the input there is no token to point at, so the problem follows the last one. */
    private func range(found: Int64): (ParsePosition, ParsePosition) {
        if (isInterpolationEnd(found)) {
            let close = beginOf(found)
            return (close, close.shift(1))
        }
        if (stream.kind(found) == K.END && last >= 0) {
            return (endOf(last), endOf(last))
        }
        (beginOf(found), endOf(found))
    }

    private func beginOf(row: Int64): ParsePosition {
        positions.at(stream.span(row).begin)
    }

    private func endOf(row: Int64): ParsePosition {
        positions.endOf(stream.span(row).begin, stream.span(row).end)
    }

    private func isInterpolationEnd(row: Int64): Bool {
        let offset = stream.span(row).begin
        stream.kind(row) == K.END && offset < stream.source.text.size && stream.source.text[offset] == b'}'
    }

    private func describe(row: Int64): String {
        let kind = stream.kind(row)
        let text = stream.raw(row)
        if (kind == K.END) {
            return if (isInterpolationEnd(row)) { "'}'" } else { "'<EOF>'" }
        }
        if (kind == K.NL) {
            return "'<NL>'"
        }
        if (kind == K.STRING_LITERAL || kind == K.MULTILINE_STRING || kind == K.MULTILINE_RAW_STRING) {
            return "'string_literal'"
        }
        if (kind == K.INTEGER_LITERAL || kind == K.FLOAT_LITERAL) {
            return "literal '${text}'"
        }
        if (kind == K.PACKAGE_IDENTIFIER) {
            return "'`${lastSegment(text)}`'"
        }
        let isKeyword = kind == K.AS || kind == K.IS || (kind.code >= K.INT8.code && kind.code < K.IDENTIFIER.code &&
            kind != K.DOLLAR && kind != K.UPPERBOUND && !TokenSpec.contextual(kind))
        if (isKeyword) { "keyword '${text}'" } else { "'${text}'" }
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
}
