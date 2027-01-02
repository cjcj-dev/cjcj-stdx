/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{EntryPoint, ParserOptions, ParseResult, Source, TokenSpec}
import cjsyntax.{lex, parse as parseCore, parseTokens as parseCoreTokens, Token as CoreToken}
import cjsyntax.EventKind as CoreEvent
import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.collection.*

/* Runs cjsyntax over a source text or a token sequence and turns its result into the tree of this package. */
class SourceParser {
    let tokens = ArrayList<ParsedToken>()
    private var complete = false

    SourceParser(private let parse: (EntryPoint) -> ParseResult, private let sink: DiagnosticSink,
        private let input: ?Tokens, private let refreshPos: Bool) {}

    static func ofText(text: String, sink: DiagnosticSink): SourceParser {
        let stream = lex(Source(text))
        SourceParser({entry => parseCore(stream, entry, options: ParserOptions(effects: true))}, sink, None, true)
    }

    static func ofTokens(tokens: Tokens, refreshPos: Bool, sink: DiagnosticSink): SourceParser {
        let rows = Array<CoreToken>(tokens.size, {i => coreToken(tokens[i], i)})
        SourceParser({entry => parseCoreTokens(rows, entry, options: ParserOptions(effects: true))}, sink, tokens, refreshPos)
    }

    func parseSourceFile(): ParsedFile {
        let builder = build(parse(EntryPoint.File)) ?? return ParsedFile()
        let file = builder.file(builder.top.items[0])
        reportWildcards(builder)
        file
    }

    /* The public fragment API accepts one declaration or expression, not a type or pattern. */
    func parseFragment(): ?ParsedNode {
        var result = parse(EntryPoint.Fragment)
        let stream = result.stream
        var start = 0
        while (TokenSpec.trivia(stream.kind(start)) || stream.kind(start) == K.SEMI) {
            start++
        }
        let kind = stream.kind(start)
        if (kind == K.END || (kind == K.ILLEGAL && stream.diagnostics.isEmpty())) {
            complete = kind == K.END
            return None
        }
        // Reuse the decoded stream when Auto chose a category outside the fragment API.
        if (needsExpression(result) || (input.isNone() && isReservedName(stream.raw(start)))) {
            result = parseCore(stream, EntryPoint.Expression,
                options: ParserOptions(effects: true, startFrom: stream.ordinal(start)))
        }
        if (kind == K.AT && startsWithMacroCall(result)) {
            return None
        }
        let builder = build(result) ?? return None
        let cursor = GreenCursor(builder.top.items)
        while (cursor.see(K.SEMI)) { cursor.take() }
        if (!cursor.seesNode) { return None }
        let node = builder.node(cursor.take())
        while (cursor.see(K.SEMI)) { cursor.take() }
        // Expression consumes at most one semicolon. Only separators may remain after it.
        var end = stream.size - 1
        while (end > 0 && (TokenSpec.trivia(stream.kind(end - 1)) || stream.kind(end - 1) == K.SEMI)) {
            end--
        }
        complete = !cursor.more && result.nextInputOrdinal >= stream.ordinal(end)
        if (let Some(expr) <- (node as ParsedExpr) && complete) {
            LosslessBuilder.allowWildcards(expr)
        }
        reportWildcards(builder)
        node
    }

    private static func needsExpression(result: ParseResult): Bool {
        for (event in result.events) {
            match (event.kind) {
                case CoreEvent.StartNode => match (event.node) {
                    case Green.Root => continue
                    case Green.Type | Green.OptionalType | Green.WildcardPattern | Green.TypePattern => return true
                    case _ => return false
                }
                case _ => ()
            }
        }
        false
    }

    func atEnd(): Bool { complete }

    func parseAnnotationArguments(): ParsedAnnotation {
        let annotation = ParsedAnnotation()
        if (let Some(builder) <- build(parse(EntryPoint.AnnotationArguments))) {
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

    private func build(result: ParseResult): ?LosslessBuilder {
        let stream = result.stream
        let positions = if (let Some(original) <- input && !refreshPos) {
            let begins = Array<ParsePosition>(min(original.size, stream.size), {i =>
                let pos = original[i].pos
                ParsePosition(pos.line, pos.column)
            })
            SourcePositions(stream, begins: begins)
        } else {
            SourcePositions(stream)
        }
        DiagnosticTranslator(result, positions, sink, input.isNone()).report()
        // Recovery tokens may lack closing delimiters. Only complete trees can be emitted.
        if (sink.hasError) { return None }
        let builder = LosslessBuilder(result, positions, sink, input.isNone())
        tokens.add(all: builder.tokens)
        builder
    }

    private static func startsWithMacroCall(result: ParseResult): Bool {
        for (event in result.events) {
            match (event.node) {
                case Green.MacroCall => return true
                case Green.Annotation | Green.LocalMode => return false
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
}

func isOverflowAnnotation(name: String): Bool {
    name == "OverflowThrowing" || name == "OverflowWrapping" || name == "OverflowSaturating"
}
