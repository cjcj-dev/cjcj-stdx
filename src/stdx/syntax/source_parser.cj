/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{EntryPoint, LexOptions, ParserOptions, ParseResult, Source, TokenSpec, TokenStream}
import cjsyntax.{lex as lexCore, parse as parseCore}
import cjsyntax.EventKind as CoreEvent
import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.ast.Tokens
import std.collection.*

/* Runs cjsyntax over a source text or a token sequence and turns its result into the tree of this package. */
class SourceParser {
    let tokens = ArrayList<ParsedToken>()
    private var consumed = -1

    SourceParser(private let stream: TokenStream, private let positions: SourcePositions, private let sink: DiagnosticSink,
        private let reserved: HashSet<Int64>) {}

    static func ofText(text: String, sink: DiagnosticSink): SourceParser {
        let stream = lexCore(Source(text))
        let reserved = HashSet<Int64>()
        for (row in 0..stream.size where stream.raw(row) == "exclave") {
            reserved.add(stream.span(row).begin)
        }
        SourceParser(stream, SourcePositions(stream), sink, reserved)
    }

    /* Tokens either keep the positions they carry or get the ones of their fresh layout. */
    static func ofTokens(tokens: Tokens, refreshPos: Bool, sink: DiagnosticSink): SourceParser {
        let offsets = ArrayList<Int64>()
        let text = layoutTokens(tokens, offsets: offsets)
        // Words such as `handle` are names unless the token says otherwise.
        let effects = tokens.iterator().any({token => isEffectKeyword(token.kind)})
        let stream = lexCore(Source(text), LexOptions(effects: effects))
        // A token says itself that it is a composite name, whatever is left of its text.
        let reserved = HashSet<Int64>()
        for (i in 0..min(tokens.size, offsets.size) where tokens[i].kind == TokenKind.PACKAGE_IDENTIFIER) {
            reserved.add(offsets[i])
        }
        if (refreshPos) {
            return SourceParser(stream, SourcePositions(stream), sink, reserved)
        }
        let begins = ArrayList<ParsePosition>()
        var index = 0
        for (row in 0..stream.size) {
            let begin = stream.span(row).begin
            while (index + 1 < offsets.size && offsets[index + 1] <= begin) {
                index++
            }
            let origin = tokens[index].pos
            begins.add(advancePosition(ParsePosition(origin.line, origin.column), text[offsets[index]..begin]))
        }
        SourceParser(stream, SourcePositions(stream, begins: begins.toArray()), sink, reserved)
    }

    func parseSourceFile(): ParsedFile {
        let builder = build(parse(EntryPoint.File))
        if (sink.hasError) {
            return ParsedFile()
        }
        let file = builder.file(builder.top.items[0])
        reportWildcards(builder)
        file
    }

    /* A single declaration or expression; `None` when the input starts with neither or contains errors. */
    func parseFragment(): ?ParsedNode {
        let start = significant(-1)
        let kind = kindAt(start)
        if (kind == K.END || startsPackageHeader(start)) {
            return None
        }
        let isDeclaration = kind == K.AT_EXCL || (startsDeclaration(start) && kind != K.EXCLAVE)
        if (!isDeclaration && !startsExpression(start) && stream.diagnostics.isEmpty()) {
            return None
        }
        let result = parse(if (isDeclaration) { EntryPoint.Declaration } else { EntryPoint.Expression })
        if (kind == K.AT && startsWithMacroCall(result)) {
            consumed = start - 1
            return None
        }
        let builder = build(result)
        if (sink.hasError) {
            return None
        }
        let node = builder.node(builder.top.items[0])
        if (let Some(expr) <- (node as ParsedExpr) && atEnd()) {
            // On its own, a fragment such as '(_, a)' is the left side of an assignment.
            LosslessBuilder.allowWildcards(expr)
        }
        reportWildcards(builder)
        node
    }

    /* Whether nothing but terminators follows what has been parsed. */
    func atEnd(): Bool {
        for (row in consumed + 1..stream.size) {
            let kind = stream.kind(row)
            if (!TokenSpec.trivia(kind) && kind != K.SEMI && kind != K.END) {
                return false
            }
        }
        true
    }

    /* The arguments of a custom annotation: `[...]` and nothing else. */
    func parseAnnotationArguments(): ParsedAnnotation {
        let builder = build(parse(EntryPoint.AnnotationArguments))
        let annotation = ParsedAnnotation()
        if (!sink.hasError) {
            let item = builder.top.items[0]
            annotation.leftSquarePos = item.begin
            annotation.rightSquarePos = item.end.shift(-1)
            annotation.args = builder.annotationArguments(item)
            annotation.begin = item.begin
            annotation.end = item.end
            reportWildcards(builder)
        }
        annotation
    }

    private func parse(entry: EntryPoint): ParseResult {
        let result = parseCore(stream, entry, options: ParserOptions(effects: true))
        for (event in result.events) {
            match (event.kind) {
                case CoreEvent.Token => consumed = max(consumed, event.index)
                case _ => ()
            }
        }
        result
    }

    private func build(result: ParseResult): LosslessBuilder {
        DiagnosticTranslator(result, positions, sink, reserved).report()
        let builder = LosslessBuilder(result, positions)
        tokens.add(all: builder.tokens)
        builder
    }

    private static func startsWithMacroCall(result: ParseResult): Bool {
        for (event in result.events) {
            match (event.node) {
                case Green.MacroCall => return true
                case Green.Annotation => return false
                case _ => ()
            }
        }
        false
    }

    private func reportWildcards(builder: LosslessBuilder): Unit {
        for (wildcard in builder.misplacedWildcards()) {
            sink.error(wildcard.begin, wildcard.end, "unexpected '_' wildcard", "expected expression, found wildcard")
        }
    }

    private static func isEffectKeyword(kind: TokenKind): Bool {
        match (kind) {
            case PERFORM | RESUME | THROWING | HANDLE => true
            case _ => false
        }
    }

    /* `exclave` is an identifier to the lexer. */
    private func kindAt(row: Int64): K {
        if (stream.raw(row) == "exclave" && reserved.contains(stream.span(row).begin)) { K.EXCLAVE } else { stream.kind(row) }
    }

    /* The next row that is neither blank nor a comment nor a terminator. */
    private func significant(row: Int64): Int64 {
        var next = row + 1
        while (next < stream.size - 1 && (TokenSpec.trivia(stream.kind(next)) || (row < 0 && stream.kind(next) == K.SEMI))) {
            next++
        }
        min(next, stream.size - 1)
    }

    private func startsPackageHeader(row: Int64): Bool {
        var next = row
        if (isVisibility(stream.kind(next))) {
            next = significant(next)
        }
        if (stream.kind(next) == K.MACRO) {
            next = significant(next)
        }
        stream.kind(next) == K.PACKAGE
    }

    private static func isVisibility(kind: K): Bool {
        kind == K.PUBLIC || kind == K.PRIVATE || kind == K.INTERNAL || kind == K.PROTECTED
    }

    private func startsDeclaration(row: Int64): Bool {
        let kind = kindAt(row)
        let next = stream.kind(significant(row))
        if (isDeclarationKeyword(kind) || kind == K.FOREIGN || (kind == K.BITNOT && next == K.INIT)) {
            return true
        }
        if (kind == K.AT) {
            return !startsAnnotatedLambda(row)
        }
        if (kind == K.EXCLAVE || kind == K.UNSAFE) {
            return next != K.LCURL
        }
        if (TokenSpec.contextual(kind)) {
            return kind != K.FEATURES && next != K.END &&
                (next.code >= K.WILDCARD.code || next == K.BITNOT || next == K.AT)
        }
        kind.code >= K.STATIC.code && kind.code <= K.OPERATOR.code && kind != K.INOUT
    }

    private static func isDeclarationKeyword(kind: K): Bool {
        kind == K.FUNC || kind == K.MACRO || kind == K.LET || kind == K.VAR || kind == K.CONST || kind == K.ENUM ||
            kind == K.TYPE || kind == K.STRUCT || kind == K.CLASS || kind == K.INTERFACE || kind == K.MAIN ||
            kind == K.EXTEND || kind == K.PROP || kind == K.INIT
    }

    /* Overflow annotations apply to lambda expressions as well as to declarations. */
    private func startsAnnotatedLambda(row: Int64): Bool {
        let name = significant(row)
        stream.kind(row) == K.AT && isOverflowAnnotation(stream.raw(name)) && stream.kind(significant(name)) == K.LCURL
    }

    private func startsExpression(row: Int64): Bool {
        let kind = stream.kind(row)
        if (kind.code >= K.INT8.code && kind.code <= K.UNIT.code) {
            let next = stream.kind(significant(row))
            return next == K.LPAREN || next == K.DOT
        }
        if (kind == K.AT) {
            return startsAnnotatedLambda(row)
        }
        !(isDeclarationKeyword(kind) || kind == K.RPAREN || kind == K.RSQUARE || kind == K.RCURL || kind == K.PACKAGE ||
            kind == K.IMPORT || kind == K.CASE || kind == K.END ||
            (kind.code < K.NOT.code && kind != K.LPAREN && kind != K.LSQUARE && kind != K.LCURL && kind != K.SUB) ||
            (kind.code > K.NOT.code && kind.code < K.INT8.code && kind != K.WILDCARD))
    }
}

func isOverflowAnnotation(name: String): Bool {
    name == "OverflowThrowing" || name == "OverflowWrapping" || name == "OverflowSaturating"
}
